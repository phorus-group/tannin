#!/bin/bash
export FROM_SOURCE=all
source "$(dirname "$0")/lib.sh"

"$ENGINE_DIR/scripts/deps.sh"
"$ENGINE_DIR/scripts/hostlibs.sh"
[ "$ARCH" = x86_64 ] && "$ENGINE_DIR/scripts/llvm.sh" "$BUILD/llvm-$ARCH"

out="$BUILD/build-tools"
rm -rf "$out"
mkdir -p "$out/brew" "$out/hostlibs-src" "$DIST"
cp -R "$BUILD/hostlibs-$ARCH" "$out/"
[ "$ARCH" = x86_64 ] && cp -R "$BUILD/llvm-$ARCH" "$out/"
for name in $(jq -r 'to_entries[] | select(.value.licence_file? != null or .value.licence_extra? != null) | .key' "$PINS"); do
  mkdir -p "$out/hostlibs-src/$name"
  for file in $(jq -r --arg name "$name" '.[$name] | [.licence_file // empty] + (.licence_extra // []) | .[]' "$PINS"); do
    mkdir -p "$out/hostlibs-src/$name/$(dirname "$file")"
    cp "$BUILD/hostlibs-src/$name/$file" "$out/hostlibs-src/$name/$file"
  done
done

cellar="$(brew --cellar)"
prefix="$(brew --prefix)"
formulae=()
while IFS= read -r package; do formulae+=("$package"); done < <(jq -r '.brew[]' "$PINS")
while IFS= read -r formula; do formulae+=("$formula"); done < <(brew deps --union --formula "${formulae[@]}")
brew info --json=v2 --formula "${formulae[@]}" | jq -r '.formulae[] | "\(.name) \(.keg_only)"' | LC_ALL=C sort -u \
  | while read -r formula keg_only; do
    version="$(basename "$(cd -P "$prefix/opt/$formula" && pwd)")"
    tar -cf - -C "$cellar/$formula" "$version" | xz -T0 > "$out/brew/$formula-$version.tar.xz"
    echo "$formula $version $keg_only" >> "$out/brew/formulae.txt"
  done

jq -n --arg tag "$("$ENGINE_DIR/scripts/build-tools-version.sh")" --arg arch "$ARCH" \
  --slurpfile pins "$PINS" --rawfile brew "$out/brew/formulae.txt" \
  '{tag: $tag, arch: $arch, brew: ($brew | split("\n") | map(select(. != ""))),
    pins: ($pins[0] | {freetype, gmp, nettle, libunistring, libtasn1, gnutls, llvm} | map_values(.version // .ref))}' \
  > "$out/build-tools.json"
tar -cf - -C "$out" . | xz -T0 > "$DIST/build-tools-$ARCH.tar.xz"
echo "$DIST/build-tools-$ARCH.tar.xz"
