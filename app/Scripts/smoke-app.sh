#!/bin/bash
smoke_app() {
  local home=$1 copy="$1/smoke/Tannin.app"
  rm -rf "$1/smoke"; mkdir -p "$1/smoke"
  ditto "$ROOT/dist/Tannin.app" "$copy"
  plutil -replace CFBundleIdentifier -string app.tannin.Tannin.smoke "$copy/Contents/Info.plist"
  plutil -remove CFBundleURLTypes "$copy/Contents/Info.plist" 2>/dev/null
  plutil -remove CFBundleDocumentTypes "$copy/Contents/Info.plist" 2>/dev/null
  codesign --force --deep -s - "$copy" >/dev/null 2>&1
  SMOKE_APP="$copy"
}

smoke_app_cleanup() {
  [ -n "${SMOKE_APP:-}" ] && /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$SMOKE_APP" >/dev/null 2>&1
  defaults delete app.tannin.Tannin.smoke >/dev/null 2>&1
  [ -n "${SMOKE_APP:-}" ] && rm -rf "$(dirname "$SMOKE_APP")"
  return 0
}
