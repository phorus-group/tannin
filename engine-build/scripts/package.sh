#!/bin/bash
source "$(dirname "$0")/lib.sh"

version="$(engine_version)"
name="tannin-engine-$ARCH-$version"
mkdir -p "$DIST" "$STAGE/share/tannin"
cp "$ENGINE_DIR/bundle.json" "$STAGE/share/tannin/bundle.json"
jq -n --arg version "$version" --arg arch "$ARCH" --slurpfile pins "$(all_pins)" \
  '{version: $version, arch: $arch, pins: $pins[0]}' > "$STAGE/share/tannin/engine.json"
for lib in "$(toolchain)"/hostlibs/lib/*.dylib; do
  cp -P "$lib" "$STAGE/lib/"
done
cp -R "$(toolchain)/hostlibs/lib/gstreamer-1.0" "$STAGE/lib/"
pe_strip="$(llvm_mingw)/bin/llvm-strip"
find "$STAGE/lib" -type f \( -path '*-windows/*' \) | while read -r file; do
  "$pe_strip" --strip-debug "$file" 2> /dev/null || true
done
find "$STAGE/bin" "$STAGE/lib" -type f | while read -r file; do
  file -b "$file" | grep -q '^Mach-O' || continue
  otool -l "$file" | awk '$1 == "path" && $2 ~ /^\// {print $2}' | while read -r rpath; do
    install_name_tool -delete_rpath "$rpath" "$file"
  done
  strip -S "$file" 2> /dev/null || true
  if [ "$ARCH" = arm64 ]; then codesign -f -s - "$file" 2> /dev/null; fi
done
mask_home "$STAGE"
if [ "$ARCH" = arm64 ]; then
  codesign -f -s - --entitlements "$ENGINE_DIR/config/arm64-entitlements.plist" "$STAGE/lib/wine/aarch64-unix/wine.app"
fi
if grep -rla "$HOME" "$STAGE" > "$BUILD/home-paths.txt"; then
  echo "error: $(wc -l < "$BUILD/home-paths.txt") staged files name $HOME, listed in $BUILD/home-paths.txt" >&2
  cat "$BUILD/home-paths.txt" >&2
  exit 1
fi
"$ENGINE_DIR/scripts/licences.sh" "$STAGE/share/licenses"
rm -f "$DIST/$name.tar.xz"
(cd "$STAGE" && find . -type f -o -type l | LC_ALL=C sort > "$BUILD/package-files.txt")
tar -cJf "$DIST/$name.tar.xz" -C "$STAGE" -T "$BUILD/package-files.txt"
echo "$DIST/$name.tar.xz"
