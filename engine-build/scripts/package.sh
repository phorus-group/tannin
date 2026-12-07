#!/bin/bash
source "$(dirname "$0")/lib.sh"

version="$(engine_version)"
name="tannin-engine-$ARCH-$version"
mkdir -p "$DIST" "$STAGE/share/tannin"
cp "$ENGINE_DIR/bundle.json" "$STAGE/share/tannin/bundle.json"
jq -n --arg version "$version" --arg arch "$ARCH" --slurpfile pins "$PINS" \
  '{version: $version, arch: $arch, pins: $pins[0]}' > "$STAGE/share/tannin/engine.json"
for lib in "$BUILD/hostlibs-$ARCH"/lib/*.dylib; do
  cp -P "$lib" "$STAGE/lib/"
done
"$ENGINE_DIR/scripts/licences.sh" "$STAGE/share/licenses"
rm -f "$DIST/$name.tar.xz"
(cd "$STAGE" && find . -type f -o -type l | LC_ALL=C sort > "$BUILD/package-files.txt")
tar -cJf "$DIST/$name.tar.xz" -C "$STAGE" -T "$BUILD/package-files.txt"
echo "$DIST/$name.tar.xz"
