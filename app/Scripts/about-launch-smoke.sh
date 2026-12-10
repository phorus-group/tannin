#!/bin/zsh
# Fails when the About window, with the licence and credits, is open after a start. It opens only
# from About Tannin in the Tannin menu. Starts the build on an empty home, waits, and looks for the
# credits text in the windows of that process. Needs Accessibility for System Events.
#
# Usage: Scripts/about-launch-smoke.sh [path/to/Tannin.app]
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="${1:-$ROOT/dist/Tannin.app}"
[ -x "$SOURCE/Contents/MacOS/Tannin" ] || { echo "no app at $SOURCE (run Scripts/make-app.sh)"; exit 2; }
WORK="$ROOT/private/about-launch-smoke"; rm -rf "$WORK"; mkdir -p "$WORK/home"
H="$WORK/home"
# A copy with its own bundle id, so the start writes nothing into the defaults of the user's Tannin.
ID=app.tannin.Tannin.about-smoke
APP="$WORK/Tannin.app"; BIN="$APP/Contents/MacOS/Tannin"
ditto "$SOURCE" "$APP"
plutil -replace CFBundleIdentifier -string "$ID" "$APP/Contents/Info.plist"
codesign --force --deep -s - "$APP" 2>/dev/null
TANNIN_HOME="$H" "$BIN" >/dev/null 2>&1 &
PID=$!
sleep 8
texts=$(osascript -e "tell application \"System Events\" to tell (first process whose unix id is $PID) to get value of every text area of every scroll area of every window" 2>&1)
names=$(osascript -e "tell application \"System Events\" to tell (first process whose unix id is $PID) to get name of every window" 2>&1)
kill "$PID" 2>/dev/null; sleep 1; kill -9 "$PID" 2>/dev/null
while kill -0 "$PID" 2>/dev/null; do sleep 1; done
defaults delete "$ID" 2>/dev/null
rm -f "$HOME/Library/Preferences/$ID.plist"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$APP" 2>/dev/null
rm -rf "$WORK"
echo "windows after start: $names"
if [ -z "$names" ]; then
  echo "ABOUT LAUNCH SMOKE FAILED: System Events lists no window, Accessibility may be denied to this shell"; exit 1
fi
if echo "$texts" | grep -q "free software"; then
  echo "ABOUT LAUNCH SMOKE FAILED: the About window is open after the start"; exit 1
fi
echo "ABOUT LAUNCH SMOKE PASSED"
