#!/bin/bash
set -euo pipefail

usage() {
  echo "usage: tests/arm64-steam.sh [--dry-run] --engine <dir> [--run-seconds <n>]" >&2
  exit 2
}

root="$(cd "$(dirname "$0")/.." && pwd)"
dry_run=false
engine=""
run_seconds=300
max_processes="${MAX_PROCESSES:-20}"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=true ;;
    --engine) engine="${2:?}"; shift ;;
    --run-seconds) run_seconds="${2:?}"; shift ;;
    *) usage ;;
  esac
  shift
done
[ -n "$engine" ] || usage
case "$run_seconds" in ''|*[!0-9]*) usage ;; esac

recipe="$root/compat-data/recipes/launchers/steam.json"
installer_url="$(python3 -I -c 'import json, sys; print(next(s["url"] for s in json.load(open(sys.argv[1]))["steps"] if s["type"] == "installer"))' "$recipe")"
pin="$(python3 -I -c 'import json, sys; print(next(s["pin"]["path"] for s in json.load(open(sys.argv[1]))["steps"] if s["type"] == "pin"))' "$recipe")"

if [ "$dry_run" = true ]; then
  echo "dry run: engine $engine, installer $installer_url, pin $pin, run $run_seconds s"
  exit 0
fi

wine="$engine/bin/wine"
[ -x "$wine" ] || { echo "error: $wine does not exist" >&2; exit 1; }
[ "$(uname -m)" = arm64 ] || { echo "error: the arm64 engine runs on an arm64 Mac" >&2; exit 1; }

date="$(date -u +%Y-%m-%d)"
work="$root/tests/.work/$date"
export WINEPREFIX="$work/prefixes/arm64-steam"
export WINEDEBUG="${WINEDEBUG:--all}"
export WINEDLLOVERRIDES="mscoree,mshtml=;winedbg.exe=d"
log="$work/arm64-steam.log"
seen="$work/arm64-steam-processes.txt"
rm -rf "$WINEPREFIX"
mkdir -p "$WINEPREFIX"
trap 'rm -rf "$WINEPREFIX"' EXIT
: > "$log"
: > "$seen"

# P_TRANSLATED in the p_flag of sys/proc.h marks a process that runs under Rosetta.
note_processes() {
  local pid flags command
  while read -r pid flags command; do
    echo "$((0x$flags & 0x20000 ? 1 : 0)) $command" >> "$seen"
  done < <(for p in $(prefix_pids '[.]exe|wineserver|/bin/wine'); do ps -o pid=,flags=,command= -p "$p"; done)
}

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

watch_until() {
  local pid="$1" seconds="$2" waited=0
  while [ "$waited" -lt "$seconds" ]; do
    note_processes
    if [ "$(prefix_pids '[.]exe' | wc -l | tr -d ' ')" -gt "$max_processes" ]; then
      echo "more than $max_processes processes" >> "$log"
      "$engine/bin/wineserver" -k || true
      return 3
    fi
    if [ "$pid" != any ]; then kill -0 "$pid" 2>/dev/null || return 0; fi
    sleep 5
    waited=$((waited + 5))
  done
  return 1
}

checks=()
"$wine" wineboot -i >> "$log" 2>&1 && checks+=("wineboot=passed") || checks+=("wineboot=failed")

installer="$work/$(basename "$installer_url")"
curl -fsSL -o "$installer" "$installer_url"
"$wine" "$installer" /S >> "$log" 2>&1 &
pid=$!
if watch_until "$pid" 600 && wait "$pid"; then
  checks+=("installer=passed")
else
  checks+=("installer=failed")
fi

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

record="$root/compat-data/records/arm64/steam-$date.json"
mkdir -p "$(dirname "$record")"
python3 -I - "$record" "$date" "$("$wine" --version)" "$installer" "$WINEPREFIX/drive_c/$pin" "$seen" "$log" "${checks[@]}" <<'PY'
import json, os, platform, struct, subprocess, sys
record, date, engine, installer, pin, seen, log, *checks = sys.argv[1:]

def machine(path):
    try:
        with open(path, "rb") as f:
            data = f.read(4096)
        offset = struct.unpack_from("<I", data, 0x3C)[0]
        return {0x14C: "i386", 0x8664: "x86_64", 0xAA64: "arm64"}.get(struct.unpack_from("<H", data, offset + 4)[0], "other")
    except (OSError, struct.error):
        return None

processes = {}
with open(seen) as f:
    for line in f:
        translated, command = line.rstrip("\n").split(" ", 1)
        processes[command.replace(os.path.expanduser("~"), "~")] = translated == "1"
with open(log, errors="replace") as f:
    tail = f.read()[-4000:].replace(os.path.expanduser("~"), "~")
json.dump({
    "recipe": "steam",
    "date": date,
    "chip": subprocess.run(["sysctl", "-n", "machdep.cpu.brand_string"], capture_output=True, text=True).stdout.strip(),
    "macos": platform.mac_ver()[0],
    "macosBuild": subprocess.run(["sw_vers", "-buildVersion"], capture_output=True, text=True).stdout.strip(),
    "engine": engine,
    "installerMachine": machine(installer),
    "pinMachine": machine(pin),
    "checks": dict(c.split("=", 1) for c in checks),
    "processes": [{"command": c, "translated": t} for c, t in sorted(processes.items())],
    "log": tail,
}, open(record, "w"), indent=2)
open(record, "a").write("\n")
PY
echo "$record"
for check in "${checks[@]}"; do
  case "$check" in *=failed) exit 1 ;; esac
done
