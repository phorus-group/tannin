#!/bin/bash
source "$(dirname "$0")/lib.sh"

target="$1"
PINS="$(all_pins)"
licences="$(toolchain)/licences"
wine_src="$(source_dir "$WINE_PIN")"
dxmt_src="$(source_dir dxmt)"
mkdir -p "$target"
cp "$wine_src/COPYING.LIB" "$target/wine-COPYING.LIB"
cp "$wine_src/LICENSE" "$target/wine-LICENSE"
if [ "$ARCH" = arm64 ]; then
  cp "$BUILD/src/fex/LICENSE" "$target/fex-LICENSE"
else
  cp "$dxmt_src/LICENSE" "$target/dxmt-LICENSE"
  cp "$dxmt_src/LICENSE.OLD" "$target/dxmt-LICENSE.OLD"
  cp "$dxmt_src/COPYING.LIB" "$target/dxmt-COPYING.LIB"
fi
for name in $(jq -r 'to_entries[] | select(.value.licence_file? != null) | .key' "$PINS"); do
  cp "$licences/$name/$(pin "$name" licence_file)" "$target/$name-LICENSE"
done
for name in $(jq -r 'to_entries[] | select(.value.licence_extra? != null) | .key' "$PINS"); do
  for file in $(jq -r --arg name "$name" '.[$name].licence_extra[]' "$PINS"); do
    cp "$licences/$name/$file" "$target/$name-$(basename "$file")"
  done
done
mkdir -p "$target/wine-libs"
for file in "$wine_src/libs"/*/LICENSE* "$wine_src/libs"/*/COPYING* "$wine_src/libs"/*/COPYRIGHT*; do
  [ -f "$file" ] || continue
  cp "$file" "$target/wine-libs/$(basename "$(dirname "$file")")-$(basename "$file")"
done
cp "$ENGINE_DIR/../NOTICE.md" "$target/NOTICE.md"
tar -xzOf "$(fetch winetricks)" "winetricks-$(pin winetricks version)/COPYING" > "$target/winetricks-LICENSE"
cp "$ENGINE_DIR/../compatdb/LICENSE" "$target/compatdb-LICENSE"
cp "$ENGINE_DIR/../compatdb/LICENSE.mach9" "$target/compatdb-LICENSE.mach9"
for name in $(jq -r 'to_entries[] | select(.value.licence_url? != null) | .key' "$PINS"); do
  curl -fsSL --retry 3 -o "$target/$name-LICENSE" "$(pin "$name" licence_url)"
done
for name in $(jq -r 'to_entries[] | select(.value.bundled_licences? != null) | .key' "$PINS"); do
  for part in $(jq -r --arg name "$name" '.[$name].bundled_licences | keys[]' "$PINS"); do
    curl -fsSL --retry 3 -o "$target/$name-$part-LICENSE" "$(jq -r --arg name "$name" --arg part "$part" '.[$name].bundled_licences[$part]' "$PINS")"
  done
done
"$ENGINE_DIR/scripts/check-licences.sh" "$target"
