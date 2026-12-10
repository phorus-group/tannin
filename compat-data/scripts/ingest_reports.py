#!/usr/bin/env python3
"""Add open report issues to compat-data/reports/<game id>.jsonl.

Usage: ingest_reports.py <issues.json> <compat-data folder> <result.json>

<issues.json> is the list `gh api repos/<repo>/issues?labels=report&state=open` returns. The result
lists the issues written now, the issues whose line is already in the data and can be closed, the
issues whose game could not be matched, each with the comment for the issue, and the issues written
now that have the label report-no-game. An issue with that label that still matches no game file is
left out of the result.

The parsing comes from Scripts/ingest-report.py of highball-db at commit a2a71d5, CC0 1.0
(https://github.com/gauthierpiarrette/highball-db). Changed by Phorus Group on 2026-12-10: it reads
a list of issues instead of one issue from the environment, keys a line on the issue link, writes
no user name, and reads the version and settings fields.
"""
import difflib
import glob
import json
import os
import re
import sys

NO_GAME_LABEL = "report-no-game"
RENDERERS = {"d3dmetal", "dxmt", "dxvk", "vkd3d", "wined3d"}
NON_ANSWERS = {"not reported", "not given", "unknown", "unspecified", "n/a", "na",
               "none", "-", "?", "", "no response"}

AID = r"(?<![\d.])(\d{1,8})(?![\d.])"
LABEL_AID = re.compile(r"\b(?:steam\s*app\s*id|steam\s*id|app\s*id)\b[^0-9\n]{0,12}" + AID, re.I)
URL_AID = re.compile(r"store\.steampowered\.com/app/" + AID)
MODEL_ID = re.compile(r"(?<![A-Za-z0-9])"
                      r"(?:iMacPro|iMac|MacBookPro|MacBookAir|MacBook|Macmini|MacPro|MacStudio|Mac)"
                      r"\d{1,2},\d{1,2}(?![A-Za-z0-9.])")
CHIP = re.compile(r"^(?:apple\s+)?([ma])(\d{1,2})\s*(pro|max|ultra)?$", re.I)
MACOS_INLINE = re.compile(r"(?i)\bmacos\s+v?(\d{2}(?:\.\d{1,2}){0,2})\b")
MACOS_OK = re.compile(r"^\d{2}(\.\d{1,2}){0,2}$")
GAME_ID_OVERRIDE = re.compile(r"^\s*game_id\s*:\s*([A-Za-z0-9._-]+)\s*$", re.M)
GAME_LABELS = ["Game or launcher", "Game title", "Game", "Title"]


def norm(s):
    return re.sub(r"[^a-z0-9]+", " ", s.lower()).strip()


def strip_code(body):
    out, fenced = [], False
    for line in body.splitlines():
        if line.lstrip().startswith("```"):
            fenced = not fenced
            continue
        if fenced or line.startswith("    ") or line.startswith("\t"):
            continue
        out.append(line)
    return "\n".join(out)


def clean(v):
    v = v.strip().strip("|").strip()
    v = re.sub(r"^[*_`]+|[*_`]+$", "", v).strip()
    return re.sub(r":$", "", v).strip()


def find_label(body, names, prose=False, lines_kept=False):
    """The first value for any of `names`, from a table row, a 'Label: value' line or a '### Label'
    heading. With `prose` a heading's value is every line up to the next heading, joined into one
    line, or kept as lines with `lines_kept`."""
    want = {norm(n) for n in names}
    lines = body.splitlines()
    for i, line in enumerate(lines):
        if line.count("|") >= 2:
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if len(cells) >= 2 and norm(clean(cells[0])) in want:
                return clean(cells[1])
        m = re.match(r"^\s*(?:[-*+]\s*)?(.{1,40}?)\s*:\s*(.*)$", line)
        if m and norm(clean(m.group(1))) in want:
            return clean(m.group(2))
        m = re.match(r"^#{3,6}\s+(.+?)\s*$", line)
        if m and norm(clean(m.group(1))) in want:
            if prose:
                text = []
                for nxt in lines[i + 1:]:
                    if re.match(r"^#{1,6}\s", nxt):
                        break
                    if nxt.strip():
                        text.append(nxt.strip())
                if not text:
                    return None
                return "\n".join(text) if lines_kept else clean(" ".join(text))
            for nxt in lines[i + 1:]:
                if not nxt.strip():
                    continue
                if nxt.lstrip()[0] in "#-*+|>" or len(nxt) > 120:
                    return None
                return clean(nxt)
    return None


def answered(v):
    return v is not None and v.strip().lower() not in NON_ANSWERS


def appid_of(body):
    hits = set(LABEL_AID.findall(body)) | set(URL_AID.findall(body))
    v = find_label(body, ["Steam AppID (if a Steam game)", "Steam AppID", "Steam App ID", "AppID"])
    if v and re.fullmatch(r"\d{2,8}", v.strip()):
        hits.add(v.strip())
    return hits.pop() if len(hits) == 1 else None


def load_index(games_dir):
    appid, key, titles = {}, {}, {}
    for f in sorted(glob.glob(os.path.join(games_dir, "*.json"))):
        with open(f, encoding="utf-8") as fh:
            g = json.load(fh)
        gid = g["id"]
        titles[gid] = g.get("title", gid)
        if g.get("steam_appid"):
            appid.setdefault(str(g["steam_appid"]), gid)
        for cand in [gid, g.get("title", "")] + list(g.get("aliases") or []):
            k = norm(cand or "")
            if k:
                key.setdefault(k, gid)
    prefix = {k for k in key if any(o != k and o.startswith(k + " ") for o in key)}
    return appid, key, titles, prefix


def title_candidates(issue_title):
    cands, cur = [issue_title.strip()], issue_title.strip()
    while True:
        m = None
        for sep in (" — ", " – ", " - ", ": "):
            i = cur.rfind(sep)
            if i > 0 and (m is None or i > m[0]):
                m = (i, sep)
        if not m:
            break
        cur = cur[:m[0]].strip()
        cands.append(cur)
    return cands


def resolve(body, issue_title, appid, key, prefix):
    """(game id, how it was matched, the names tried). The game id is None when nothing matched
    or when two ways of matching disagree."""
    ids_known = set(key.values())
    m = GAME_ID_OVERRIDE.search(body)
    if m and m.group(1) in ids_known:
        return m.group(1), "maintainer", []
    a = appid_of(body)
    tried, by = [], {}
    if a and a in appid:
        by["appid"] = appid[a]
    for label in GAME_LABELS:
        v = find_label(body, [label])
        if answered(v):
            tried.append(v)
            if norm(v) in key:
                by["body-label"] = key[norm(v)]
            break
    for cand in title_candidates(issue_title):
        tried.append(cand)
        if norm(cand) in key:
            by.setdefault("title-prefix", key[norm(cand)])
            break
    ids = set(by.values())
    if len(ids) != 1:
        return None, ", ".join(f"{k} {v}" for k, v in sorted(by.items())), tried
    via = "+".join(k for k in ("appid", "body-label", "title-prefix") if k in by)
    if via == "title-prefix" and norm(next(c for c in tried if norm(c) in key)) in prefix:
        return None, "", tried
    return ids.pop(), via, tried


def extract(body):
    b = strip_code(body)
    rec = {"steam_appid": appid_of(b)}

    r = find_label(b, ["Rating", "Score"])
    rec["rating"] = r[0] if answered(r) and r[0] in "12345" else None

    v = find_label(b, ["Renderer", "Graphics mode", "Graphics backend", "Backend"])
    val = re.sub(r"\s*\([^)]*\)$", "", v).strip().lower() if answered(v) else None
    rec["renderer"] = val if val in RENDERERS else None

    c = find_label(b, ["Chip", "CPU", "SoC"])
    c = re.sub(r"\s*\([^)]*\)$", "", c).strip() if answered(c) else None
    g = CHIP.match(c) if c else None
    rec["chip"] = ("Apple " + g.group(1).upper() + g.group(2) + (" " + g.group(3).capitalize() if g.group(3) else "")) if g else None

    mv = find_label(b, ["macOS version", "macOS", "macOS ver", "OS version"])
    rec["macos"] = None
    if answered(mv) and MACOS_OK.match(mv) and 10 <= int(mv.split(".")[0]) <= 30:
        rec["macos"] = mv
    elif mv is None:
        hits = set(MACOS_INLINE.findall(b))
        if len(hits) == 1:
            h = hits.pop()
            if MACOS_OK.match(h) and 10 <= int(h.split(".")[0]) <= 30:
                rec["macos"] = h

    ids = list(dict.fromkeys(MODEL_ID.findall(b)))
    rec["model_identifier"] = ids[0] if len(ids) == 1 else None

    e = find_label(b, ["Engine id", "Engine"])
    rec["engine"] = e if answered(e) else None

    ver = find_label(b, ["Tannin version", "Highball version", "Version"])
    rec["version"] = ver if answered(ver) else None

    s = find_label(b, ["Environment settings", "Settings"], prose=True, lines_kept=True)
    rec["settings"] = s if answered(s) else None

    n = find_label(b, ["Notes", "Test notes"], prose=True)
    rec["notes"] = n if answered(n) else None
    s = find_label(b, ["Session"])
    rec["session"] = s if answered(s) else None
    if rec["notes"] is None and rec["session"]:
        rec["notes"] = rec["session"]
    w = find_label(b, ["What was not perfect?", "What was not perfect"], prose=True)
    rec["issues"] = w if answered(w) else None
    return rec


def ingested_sources(reports_dir):
    found = {}
    for f in sorted(glob.glob(os.path.join(reports_dir, "*.jsonl"))):
        with open(f, encoding="utf-8") as fh:
            for i, line in enumerate(fh, 1):
                if not line.strip():
                    continue
                try:
                    rec = json.loads(line)
                except json.JSONDecodeError as e:
                    sys.exit(f"{f}:{i} is not JSON ({e})")
                if rec.get("source"):
                    found[rec["source"]] = os.path.basename(f)
    return found


def append(path, rec):
    lead = ""
    if os.path.exists(path) and os.path.getsize(path):
        with open(path, "rb") as f:
            f.seek(-1, os.SEEK_END)
            lead = "" if f.read(1) == b"\n" else "\n"
    with open(path, "a", encoding="utf-8") as f:
        f.write(lead + json.dumps(rec, ensure_ascii=False) + "\n")


def suggestions(tried, key, titles):
    scored = []
    for cand in tried:
        for k, gid in key.items():
            s = difflib.SequenceMatcher(None, norm(cand), k).ratio()
            if s >= 0.75:
                scored.append((s, gid))
    best = []
    for _, gid in sorted(scored, key=lambda x: (-x[0], x[1])):
        if gid not in best:
            best.append(gid)
    return [f"- `{gid}`, {titles[gid]}" for gid in best[:3]]


def no_game_comment(tried, near):
    names = " or ".join(f"\"{c}\"" for c in dict.fromkeys(tried)) or "the issue"
    text = f"This report was not added because no game file in `compat-data/games` matches {names}.\n\n"
    if near:
        text += "Similar game files:\n" + "\n".join(near) + "\n\n"
    text += ("Edit the issue and add the line `game_id: <id>` with the id of the right game file. "
             "The report is checked again on the next run.")
    return text


def main():
    if len(sys.argv) != 4:
        sys.exit("usage: ingest_reports.py <issues.json> <compat-data folder> <result.json>")
    issues_path, data, out = sys.argv[1:]
    with open(issues_path, encoding="utf-8") as f:
        issues = json.load(f)
    reports_dir = os.path.join(data, "reports")
    appid, key, titles, prefix = load_index(os.path.join(data, "games"))
    done = ingested_sources(reports_dir)
    result = {"written": [], "close": [], "no_game": [], "unlabel": []}

    for issue in sorted(issues, key=lambda i: i["number"]):
        if "pull_request" in issue:
            continue
        labelled = NO_GAME_LABEL in {l["name"] for l in issue.get("labels", [])}
        number, source = issue["number"], issue["html_url"]
        if source in done:
            result["close"].append({"number": number, "comment":
                                    f"Added to `compat-data/reports/{done[source]}`."})
            continue
        body = issue.get("body") or ""
        gid, via, tried = resolve(body, issue.get("title") or "", appid, key, prefix)
        if gid is None:
            if labelled:
                continue
            result["no_game"].append({"number": number,
                                      "comment": no_game_comment(tried, suggestions(tried, key, titles))})
            continue
        name = find_label(strip_code(body), GAME_LABELS)
        rec = {"issue": number, "source": source, "date": issue["created_at"],
               "title": name if answered(name) else titles[gid],
               "game_id": gid, "resolved_via": via, **extract(body), "ingested_by": "workflow"}
        os.makedirs(reports_dir, exist_ok=True)
        append(os.path.join(reports_dir, f"{gid}.jsonl"), rec)
        done[source] = f"{gid}.jsonl"
        result["written"].append({"number": number, "path": f"compat-data/reports/{gid}.jsonl"})
        if labelled:
            result["unlabel"].append(number)

    with open(out, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=2, ensure_ascii=False)
    print(f"{len(result['written'])} written, {len(result['close'])} to close, "
          f"{len(result['no_game'])} without a game")


if __name__ == "__main__":
    main()
