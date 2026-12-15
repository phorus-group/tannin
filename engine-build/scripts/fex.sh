#!/bin/bash
source "$(dirname "$0")/lib.sh"

if from_source fex; then
  src="$(checkout_pin fex "${FEX_COMMIT:-}" "${FEX_SOURCE:-}")"
  git -C "$src" submodule update -q --init --recursive --depth 1
  tree="$BUILD/fex/stage"
  LLVM_MINGW="$(llvm_mingw)" FEX_SRC="$src" BUILD_DIR="$BUILD/fex/build" DESTDIR="$tree" \
    "$src/.github/scripts/build-macos.sh"
else
  release="$(unpack_release fex)"
  check_release_commit fex "$release"
  tree="$release/stage"
fi

mkdir -p "$STAGE/lib/wine/aarch64-windows" "$STAGE/lib/wine/aarch64-unix"
for file in aarch64-windows/libwow64fex.dll aarch64-windows/libarm64ecfex.dll \
  aarch64-unix/libwow64fex.so aarch64-unix/libarm64ecfex.so; do
  cp "$tree/lib/wine/$file" "$STAGE/lib/wine/$file"
done
cp "$tree/lib/wine/aarch64-windows/libarm64ecfex.dll" "$STAGE/lib/wine/aarch64-windows/xtajit64.dll"
cp "$tree/lib/wine/aarch64-windows/libwow64fex.dll" "$STAGE/lib/wine/aarch64-windows/xtajit.dll"
