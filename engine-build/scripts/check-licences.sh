#!/bin/bash
# Fails when a part of the engine has no licence text in the given folder, which licences.sh
# fills. Each pin in the engine, each library its archive or source has inside, and each library
# Wine builds from its libs folder needs its own file.
source "$(dirname "$0")/lib.sh"

dir="$1"
PINS="$(all_pins)"
missing=()

need() {
  compgen -G "$dir/$1" > /dev/null || missing+=("$1")
}

need NOTICE.md
need wine-COPYING.LIB
need dxmt-COPYING.LIB
for name in $(jq -r 'to_entries[] | select(.value.in_engine? == true) | .key' "$PINS"); do
  case "$name:$ARCH" in
    wine-arm64:*) continue ;;
    fex:x86_64 | mesa:x86_64 | vulkan-loader:x86_64 | dxvk-macos:arm64) continue ;;
  esac
  need "$name-LICENSE"
  for part in $(jq -r --arg name "$name" '.[$name].bundled_licences // {} | keys[]' "$PINS"); do
    need "$name-$part-LICENSE"
  done
  for file in $(jq -r --arg name "$name" '.[$name].licence_extra // [] | .[]' "$PINS"); do
    need "$name-$(basename "$file")"
  done
done

# Folders of Wine's libs that have only Wine's own code, or SQLite, which is in the public domain.
wine_own=" adsiid dmoguids dxerr8 dxerr9 dxguid mfuuid sqlite3 strmbase strmiids strsafe uuid wbemuuid winecrt0 wmcodecdspuuid "
for lib in "$(source_dir "$WINE_PIN")/libs"/*/; do
  lib="$(basename "$lib")"
  [[ "$wine_own" == *" $lib "* ]] && continue
  need "wine-libs/$lib-*"
done

if [ ${#missing[@]} -gt 0 ]; then
  echo "error: no licence text in $dir for: ${missing[*]}" >&2
  exit 1
fi
