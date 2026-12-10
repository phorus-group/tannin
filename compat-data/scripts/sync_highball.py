#!/usr/bin/env python3
"""Copy the reports and game files highball-db changed since the commit in highball-db-commit.txt.

Usage: sync_highball.py <highball-db clone> <compat-data folder> [<ref>]

A report line of highball-db is keyed by its issue number among the lines without `source`, and a
new version of the line replaces the old one. Lines with `source` come from Tannin's own issues and
stay. A game file takes each field highball-db changed, unless Tannin changed the same field too;
then Tannin's value stays and the field is printed. A game file highball-db deleted is deleted only
when Tannin did not change it. Nothing is read from db/derived/, which is ODbL.
"""
import json
import os
import subprocess
import sys

COMMIT_FILE = "highball-db-commit.txt"


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], check=True, capture_output=True).stdout


def show(repo, ref, path):
    try:
        return git(repo, "show", f"{ref}:{path}").decode("utf-8")
    except subprocess.CalledProcessError:
        return None


def changed(repo, base, head):
    out = git(repo, "diff", "--name-status", "--no-renames", base, head, "--", "db/games", "db/reports").decode()
    for line in out.splitlines():
        status, path = line.split("\t", 1)
        if path.startswith("db/derived/"):
            continue
        yield status, path


def dump(obj):
    return json.dumps(obj, indent=2, ensure_ascii=False) + "\n"


def merge_game(base_text, theirs_text, ours_text, name, kept):
    if ours_text is None or ours_text == base_text:
        return theirs_text
    base, theirs, ours = json.loads(base_text or "{}"), json.loads(theirs_text), json.loads(ours_text)
    merged = dict(ours)
    for k in list(base) + [k for k in theirs if k not in base]:
        if base.get(k) == theirs.get(k) or ours.get(k) == theirs.get(k):
            continue
        if k in ours and ours.get(k) != base.get(k):
            kept.append(f"{name} {k}: kept Tannin's value over highball-db")
            continue
        if k in theirs:
            merged[k] = theirs[k]
        else:
            merged.pop(k, None)
    if merged == theirs:
        return theirs_text
    return ours_text if merged == ours else dump(merged)


def merge_reports(base_text, theirs_text, ours_text):
    def parse(text):
        return [l for l in (text or "").splitlines() if l.strip()]

    def key(line):
        rec = json.loads(line)
        return None if rec.get("source") else (rec.get("issue") if rec.get("issue") is not None else line)

    theirs = parse(theirs_text)
    by_key = {key(l): l for l in theirs}
    gone = {key(l) for l in parse(base_text)} - set(by_key)
    out, seen = [], set()
    for line in parse(ours_text):
        k = key(line)
        if k is None:
            out.append(line)
        elif k in by_key:
            out.append(by_key[k])
            seen.add(k)
        elif k not in gone:
            out.append(line)
    out += [l for l in theirs if key(l) not in seen]
    return "".join(l + "\n" for l in out)


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def read(path):
    if not os.path.exists(path):
        return None
    with open(path, encoding="utf-8") as f:
        return f.read()


def main():
    if len(sys.argv) not in (3, 4):
        sys.exit("usage: sync_highball.py <highball-db clone> <compat-data folder> [<ref>]")
    repo, data = sys.argv[1], sys.argv[2]
    head = git(repo, "rev-parse", sys.argv[3] if len(sys.argv) == 4 else "HEAD").decode().strip()
    base = read(os.path.join(data, COMMIT_FILE)).strip()
    kept, counts = [], {"games": 0, "reports": 0}

    for status, path in changed(repo, base, head):
        folder, name = path.split("/")[1], os.path.basename(path)
        target = os.path.join(data, folder, name)
        ours = read(target)
        if status == "D":
            if folder == "games" and ours is not None and ours != show(repo, base, path):
                kept.append(f"{name}: deleted in highball-db, kept Tannin's changed file")
                continue
            if folder == "reports" and ours is not None:
                rest = merge_reports(show(repo, base, path), "", ours)
                if rest:
                    write(target, rest)
                    counts[folder] += 1
                    continue
            if ours is not None:
                os.remove(target)
                counts[folder] += 1
            continue
        theirs = show(repo, head, path)
        if folder == "games":
            new = merge_game(show(repo, base, path), theirs, ours, name, kept)
        else:
            new = merge_reports(show(repo, base, path), theirs, ours)
        if new != ours:
            write(target, new)
            counts[folder] += 1

    write(os.path.join(data, COMMIT_FILE), head + "\n")
    print(f"highball-db {base[:7]} to {head[:7]}: {counts['games']} game files and "
          f"{counts['reports']} report files changed")
    for line in kept:
        print(line)


if __name__ == "__main__":
    main()
