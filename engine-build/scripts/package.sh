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
hostlib_rpath="$BUILD/hostlibs-$ARCH/lib"
pe_strip="$(llvm_mingw)/bin/llvm-strip"
find "$STAGE/lib" -type f \( -path '*-windows/*' \) | while read -r file; do
  "$pe_strip" --strip-debug "$file" 2> /dev/null || true
done
find "$STAGE/bin" "$STAGE/lib" -type f | while read -r file; do
  file -b "$file" | grep -q '^Mach-O' || continue
  if otool -l "$file" | grep -q "path $hostlib_rpath "; then
    install_name_tool -delete_rpath "$hostlib_rpath" "$file"
  fi
  strip -S "$file" 2> /dev/null || true
  if [ "$ARCH" = arm64 ]; then codesign -f -s - "$file" 2> /dev/null; fi
done
{ grep -rl "$BUILD/" "$STAGE/include" 2> /dev/null || true; } | while read -r file; do
  sed -i '' "s|$BUILD/src/wine/||g; s|$BUILD/obj/wine-$ARCH/||g" "$file"
done
home_mask="/$(printf '%*s' $((${#HOME} - 1)) '' | tr ' ' '_')"
{ grep -rla "$HOME" "$STAGE/lib" || true; } | while read -r file; do
  file -b "$file" | grep -q '^Mach-O' || continue
  HOME_PATH="$HOME" HOME_MASK="$home_mask" perl -pi -e 's/\Q$ENV{HOME_PATH}\E/$ENV{HOME_MASK}/g' "$file"
  codesign -f -s - "$file" 2> /dev/null
done
if [ "$ARCH" = arm64 ]; then
  codesign -f -s - --entitlements "$ENGINE_DIR/config/arm64-entitlements.plist" "$STAGE/lib/wine/aarch64-unix/wine.app"
fi
if grep -rla "$HOME" "$STAGE" > "$BUILD/home-paths.txt"; then
  echo "error: $(wc -l < "$BUILD/home-paths.txt") staged files name $HOME, listed in $BUILD/home-paths.txt" >&2
  exit 1
fi
"$ENGINE_DIR/scripts/licences.sh" "$STAGE/share/licenses"
rm -f "$DIST/$name.tar.xz"
(cd "$STAGE" && find . -type f -o -type l | LC_ALL=C sort > "$BUILD/package-files.txt")
tar -cJf "$DIST/$name.tar.xz" -C "$STAGE" -T "$BUILD/package-files.txt"
echo "$DIST/$name.tar.xz"
