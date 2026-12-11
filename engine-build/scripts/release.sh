#!/bin/bash
source "$(dirname "$0")/lib.sh"

part="$1"
version="${RELEASE_VERSION:?RELEASE_VERSION is the tag of the release}"
out="$BUILD/release-file/$part"
rm -rf "$out"
mkdir -p "$out/src" "$DIST"

case "$part" in
  wine)
    src="$BUILD/src/wine"
    mask_home "$STAGE/lib"
    cp -R "$STAGE" "$out/stage"
    cp "$src/COPYING.LIB" "$src/LICENSE" "$out/src/"
    for dir in "$src/libs"/*/; do
      lib="$(basename "$dir")"
      mkdir -p "$out/src/libs/$lib"
      find "$dir" -maxdepth 1 -type f \( -name 'LICENSE*' -o -name 'COPYING*' -o -name 'COPYRIGHT*' \) -exec cp {} "$out/src/libs/$lib/" \;
    done
    jq -n --arg version "$version" --arg arch "$ARCH" --arg commit "$(git -C "$src" rev-parse HEAD)" \
      '{version: $version, arch: $arch, commit: $commit}' > "$out/release.json"
    ;;
  dxmt)
    src="$BUILD/src/dxmt"
    cp -R "$BUILD/graphics/dxmt" "$out/dxmt"
    cp "$src/LICENSE" "$src/LICENSE.OLD" "$src/COPYING.LIB" "$out/src/"
    jq -n --arg version "$version" --arg arch "$ARCH" --arg commit "$(git -C "$src" rev-parse HEAD)" \
      --arg wine_commit "$(pin wine commit)" \
      '{version: $version, arch: $arch, commit: $commit, wine_commit: $wine_commit}' > "$out/release.json"
    ;;
  *)
    echo "error: $part has no release file, use wine or dxmt" >&2
    exit 1
    ;;
esac

file="$DIST/$part-$version-$ARCH.tar.xz"
rm -f "$file"
tar -cf - -C "$out" . | xz -T0 > "$file"
echo "$file"
