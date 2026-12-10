#!/bin/bash
set -euo pipefail

usage() {
  echo "usage: tests/daily.sh [--dry-run] [--publish] (--engine <dir> | --release <tag>) [--launchers <id ...>] [--run-seconds <n>]" >&2
  exit 2
}

root="$(cd "$(dirname "$0")/.." && pwd)"
dry_run=false
publish=false
engine=""
release=""
launchers="steam"
run_seconds=180
max_processes="${MAX_PROCESSES:-20}"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=true ;;
    --publish) publish=true ;;
    --engine) engine="${2:?}"; shift ;;
    --release) release="${2:?}"; shift ;;
    --launchers) launchers="${2:?}"; shift ;;
    --run-seconds) run_seconds="${2:?}"; shift ;;
    *) usage ;;
  esac
  shift
done

if [ -n "$engine" ] && [ -n "$release" ]; then usage; fi
if [ -z "$engine" ] && [ -z "$release" ]; then usage; fi
case "$run_seconds" in ''|*[!0-9]*) usage ;; esac

for tool in python3 curl shasum; do
  command -v "$tool" > /dev/null || { echo "error: $tool is missing" >&2; exit 1; }
done
if [ -n "$release" ] || [ "$publish" = true ]; then
  command -v gh > /dev/null || { echo "error: gh is missing" >&2; exit 1; }
fi

recipe_files=()
for id in $launchers; do
  file="$root/compat-data/recipes/launchers/$id.json"
  [ -f "$file" ] || { echo "error: no recipe $file" >&2; exit 1; }
  python3 -I -c 'import json, sys; r = json.load(open(sys.argv[1])); assert any(s["type"] == "installer" for s in r["steps"]), "no installer step"; assert any(s["type"] == "pin" for s in r["steps"]), "no pin step"' "$file" \
    || { echo "error: $file has no installer or no pin step" >&2; exit 1; }
  recipe_files+=("$file")
done

if [ "$dry_run" = true ]; then
  echo "dry run: launchers $launchers, engine ${engine:-release $release}, run $run_seconds s, publish $publish"
  exit 0
fi

date="$(date -u +%Y-%m-%d)"
work="$root/tests/.work/$date"
mkdir -p "$work"

if [ -n "$release" ]; then
  gh release download "$release" -R phorus-group/tannin -p 'tannin-engine-x86_64-*.tar.xz' -D "$work" --clobber
  mkdir -p "$work/engine"
  tar -xJf "$work"/tannin-engine-x86_64-*.tar.xz -C "$work/engine"
  engine="$(dirname "$(dirname "$(find "$work/engine" -path '*/bin/wine' -type f | head -n 1)")")"
fi
wine="$engine/bin/wine"
[ -x "$wine" ] || { echo "error: $wine does not exist" >&2; exit 1; }
engine_version="$(cat "$engine/VERSION" 2>/dev/null || "$wine" --version)"

export WINEDEBUG="${WINEDEBUG:--all}"
export WINEDLLOVERRIDES="mscoree,mshtml=;winedbg.exe=d"

prefix_pids() {
  local pid cwd up
  for pid in $(pgrep -f "$1"); do
    cwd=$(lsof -a -p "$pid" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p')
    case "$cwd" in "$WINEPREFIX"|"$WINEPREFIX"/*) echo "$pid"; continue ;; esac
    up=$pid
    while [ -n "$up" ] && [ "$up" -gt 1 ]; do
      [ "$up" = "$$" ] && { echo "$pid"; break; }
      up=$(ps -o ppid= -p "$up" 2>/dev/null | tr -d ' ')
    done
  done
}

wine_processes() {
  prefix_pids '[.]exe' | wc -l | tr -d ' '
}

watch_until() {
  local pid="$1" seconds="$2" waited=0
  while [ "$waited" -lt "$seconds" ]; do
    if [ "$(wine_processes)" -gt "$max_processes" ]; then
      echo "more than $max_processes processes in $WINEPREFIX" >&2
      "$engine/bin/wineserver" -k || true
      return 3
    fi
    if [ "$pid" != any ]; then kill -0 "$pid" 2>/dev/null || return 0; fi
    sleep 5
    waited=$((waited + 5))
  done
  return 1
}

records=()
failed=()
for file in "${recipe_files[@]}"; do
  id="$(basename "$file" .json)"
  export WINEPREFIX="$work/prefixes/$id"
  log="$work/$id.log"
  rm -rf "$WINEPREFIX"
  mkdir -p "$WINEPREFIX"
  checks=()

  "$wine" wineboot -i >> "$log" 2>&1 && checks+=("wineboot=passed") || checks+=("wineboot=failed")

  installer_result=passed
  while IFS='|' read -r url sha256 arguments; do
    target="$work/$(basename "$url")"
    curl -fsSL -o "$target" "$url" || { installer_result=failed; continue; }
    if [ -n "$sha256" ] && ! echo "$sha256  $target" | shasum -a 256 -c - > /dev/null; then
      installer_result=failed
      continue
    fi
    read -r -a args <<< "$arguments"
    "$wine" "$target" "${args[@]}" >> "$log" 2>&1 &
    pid=$!
    if watch_until "$pid" 600; then
      wait "$pid" || installer_result=failed
    else
      installer_result=failed
    fi
  done < <(python3 -I -c 'import json, sys
for s in json.load(open(sys.argv[1]))["steps"]:
    if s["type"] == "installer":
        print(s["url"], s.get("sha256") or "", " ".join(s.get("arguments", [])), sep="|")' "$file")
  checks+=("installer=$installer_result")

  pin="$(python3 -I -c 'import json, sys; print(next(s["pin"]["path"] for s in json.load(open(sys.argv[1]))["steps"] if s["type"] == "pin"))' "$file")"
  if [ -f "$WINEPREFIX/drive_c/$pin" ]; then
    checks+=("pin-file=passed")
    WINEMSYNC=0 WINEESYNC=0 "$wine" "C:/$pin" >> "$log" 2>&1 &
    status=0
    watch_until any "$run_seconds" || status=$?
    if [ "$status" != 3 ] && [ -n "$(prefix_pids "$(basename "$pin")")" ]; then
      checks+=("pin-runs=passed")
    else
      checks+=("pin-runs=failed")
    fi
  else
    checks+=("pin-file=failed" "pin-runs=failed")
  fi
  "$engine/bin/wineserver" -k 2>/dev/null || true

  record="$root/compat-data/records/daily/$id-$date.json"
  mkdir -p "$(dirname "$record")"
  python3 -I - "$record" "$id" "$date" "$engine_version" "$(git -C "$root" log -1 --format=%h -- "$file")" "$log" "${checks[@]}" <<'PY'
import json, os, platform, subprocess, sys
record, recipe, date, engine, recipe_commit, log, *checks = sys.argv[1:]
chip = subprocess.run(["sysctl", "-n", "machdep.cpu.brand_string"], capture_output=True, text=True).stdout.strip()
build = subprocess.run(["sw_vers", "-buildVersion"], capture_output=True, text=True).stdout.strip()
with open(log, errors="replace") as f:
    tail = f.read()[-4000:].replace(os.path.expanduser("~"), "~")
json.dump({
    "recipe": recipe,
    "date": date,
    "chip": chip,
    "macos": platform.mac_ver()[0],
    "macosBuild": build,
    "engine": engine,
    "recipeCommit": recipe_commit,
    "checks": dict(c.split("=", 1) for c in checks),
    "log": tail,
}, open(record, "w"), indent=2)
open(record, "a").write("\n")
PY
  records+=("$record")
  for check in "${checks[@]}"; do
    case "$check" in *=failed) failed+=("$id ${check%=failed}") ;; esac
  done
done

printf '%s\n' "${records[@]}"
if [ "$publish" = true ]; then
  branch="daily/$date"
  git -C "$root" switch -c "$branch"
  git -C "$root" add "${records[@]}"
  git -C "$root" commit -m "Add the daily store client records of $date"
  git -C "$root" push origin "$branch"
  gh pr create -R phorus-group/tannin --head "$branch" --title "Add the daily store client records of $date" --body ""
  if [ "${#failed[@]}" -gt 0 ]; then
    gh issue create -R phorus-group/tannin --label daily-failure --title "Daily store client run failed on $date" \
      --body "$(printf -- '- %s\n' "${failed[@]}")"
  fi
fi
[ "${#failed[@]}" -eq 0 ]
