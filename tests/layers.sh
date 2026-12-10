#!/bin/bash
set -euo pipefail

usage() {
  echo "usage: tests/layers.sh [--dry-run] --engine <dir> [--layers <name ...>] [--run-seconds <n>]" >&2
  exit 2
}

root="$(cd "$(dirname "$0")/.." && pwd)"
dry_run=false
engine=""
layers="wined3d dxmt"
run_seconds=60
max_processes="${MAX_PROCESSES:-20}"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=true ;;
    --engine) engine="${2:?}"; shift ;;
    --layers) layers="${2:?}"; shift ;;
    --run-seconds) run_seconds="${2:?}"; shift ;;
    *) usage ;;
  esac
  shift
done

[ -n "$engine" ] || usage
case "$run_seconds" in ''|*[!0-9]*) usage ;; esac
read -r -a layer_list <<< "$layers"
for layer in "${layer_list[@]}"; do
  case "$layer" in wined3d|dxmt) ;; *) echo "error: unknown layer $layer" >&2; exit 2 ;; esac
done

program="$root/tests/feature-support/check-feature-support.exe"
if [ "$dry_run" = true ]; then
  echo "dry run: layers $layers, engine $engine, run $run_seconds s"
  exit 0
fi
[ -f "$program" ] || { echo "error: build $program with make -C tests/feature-support" >&2; exit 1; }
wine="$engine/bin/wine"
[ -x "$wine" ] || { echo "error: $wine does not exist" >&2; exit 1; }

date="$(date -u +%Y-%m-%d)"
work="$root/tests/.work/$date/layers"
rm -rf "$work"
mkdir -p "$work"
export WINEPREFIX="$work/prefix" WINEDEBUG="${WINEDEBUG:--all}" WINEMSYNC=0 WINEESYNC=0
export WINEDLLOVERRIDES="mscoree,mshtml=;winedbg.exe=d"
"$wine" wineboot -i > "$work/wineboot.log" 2>&1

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

for layer in "${layer_list[@]}"; do
  WINE_COMPATDB="exe=check-feature-support.exe;dxgi=$layer" "$wine" "$program" > "$work/$layer.json" 2> "$work/$layer.log" &
  pid=$!
  waited=0
  breach=""
  while kill -0 "$pid" 2> /dev/null && [ "$waited" -lt "$run_seconds" ]; do
    if [ "$(prefix_pids '[.]exe' | wc -l | tr -d ' ')" -gt "$max_processes" ]; then
      echo "stopped: more than $max_processes processes" >> "$work/$layer.log"
      breach="more than $max_processes processes"
      break
    fi
    sleep 1
    waited=$((waited + 1))
  done
  kill "$pid" 2> /dev/null || true
  status=0
  wait "$pid" || status=$?
  "$engine/bin/wineserver" -k 2> /dev/null || true
  [ "$waited" -ge "$run_seconds" ] && breach="ran past $run_seconds s"
  [ -n "$breach" ] && [ "$status" = 0 ] && status=124
  echo "$status" > "$work/$layer.status"
done

record="$root/compat-data/records/layers/feature-support-$date.json"
mkdir -p "$(dirname "$record")"
python3 -I - "$work" "$record" "$(cd "$engine" && pwd)" "$("$wine" --version)" "$(sysctl -n machdep.cpu.brand_string)" "$(sw_vers -productVersion)" "$date" "${layer_list[@]}" <<'PY'
import json, sys
work, record, engine_dir, engine, chip, macos, date, *layers = sys.argv[1:]
rows = []
for layer in layers:
    status = int(open(f"{work}/{layer}.status").read())
    text = open(f"{work}/{layer}.json").read()
    try:
        output = json.loads(text)
    except ValueError:
        output = None
    log = [line for line in open(f"{work}/{layer}.log", errors="replace").read().splitlines() if line.startswith("compatdb:")]
    log = [line.replace(engine_dir, "<engine>") for line in log]
    start = next((i for i, line in enumerate(log) if "check-feature-support.exe" in line), 0)
    rows.append({"layer": layer, "exit": status, "output": output, "compatdb": log[start:start + 3]})
json.dump({"date": date, "chip": chip, "macos": macos, "engine": engine,
           "program": "tests/feature-support/check-feature-support.exe",
           "provenance": "tests/layers.sh on a Phorus Group Mac", "layers": rows},
          open(record, "w"), indent=2)
open(record, "a").write("\n")
PY
echo "$record"
for layer in "${layer_list[@]}"; do
  [ "$(cat "$work/$layer.status")" = 0 ] || { echo "the $layer run exited with $(cat "$work/$layer.status")" >&2; exit 1; }
done
