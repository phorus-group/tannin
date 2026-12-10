#!/bin/zsh
# Fails when a part of the bundle has no licence text: each Swift package, each framework, each
# tool and the Wine loader helper.
set -euo pipefail
cd "$(dirname "$0")/.."
APP="${1:-dist/Tannin.app}"
LICENCES="$APP/Contents/Resources/licenses"
missing=()
need() { [ -f "$1" ] || missing+=("${1#$APP/}") }

need "$LICENCES/LICENSE"
need "$LICENCES/NOTICE.md"
need "$LICENCES/tannin-NOTICE.md"
need "$LICENCES/compat-data-LICENSE"
for identity in $(jq -r '.pins[].identity' Package.resolved); do
  found=$(find "$LICENCES" -maxdepth 1 -iname "$identity-LICENSE" | head -1)
  [ -n "$found" ] || missing+=("Contents/Resources/licenses/$identity-LICENSE")
done
for framework in "$APP"/Contents/Frameworks/*.framework(N); do
  need "$LICENCES/$(basename "$framework" .framework)-LICENSE"
done
for tool in "$APP"/Contents/Resources/tools/*(N); do
  case "$tool" in *.LICENSE|*/lipo) continue ;; esac
  need "$tool.LICENSE"
done
for helper in "$APP"/Contents/Helpers/*.app(N); do
  need "$LICENCES/$(basename "$helper" .app)-LICENSE"
done

if (( ${#missing} )); then
  echo "error: no licence text in $APP for: ${missing[*]}" >&2
  exit 1
fi
