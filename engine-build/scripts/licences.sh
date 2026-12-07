#!/bin/bash
source "$(dirname "$0")/lib.sh"

target="$1"
mkdir -p "$target"
cp "$BUILD/src/wine/COPYING.LIB" "$target/wine-COPYING.LIB"
cp "$BUILD/src/wine/LICENSE" "$target/wine-LICENSE"
for name in $(jq -r 'to_entries[] | select(.value.licence_url? != null) | .key' "$PINS"); do
  curl -fsSL --retry 3 -o "$target/$name-LICENSE" "$(pin "$name" licence_url)"
done
