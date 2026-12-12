#!/bin/bash
source "$(dirname "$0")/lib.sh"

src="$BUILD/src/fex"
work="$BUILD/fex"
commit="$(pin fex commit)"
if [ ! -d "$src/.git" ]; then
  mkdir -p "$src"
  git -C "$src" init -q
fi
git -C "$src" fetch -q --depth 1 "${FEX_SOURCE:-$(pin fex url)}" "$commit"
git -C "$src" checkout -q --force "$commit"
git -C "$src" submodule update -q --init --recursive --depth 1

mingw_bin="$(llvm_mingw)/bin"
for target in wow64 arm64ec; do
  case "$target" in
    wow64) triple=aarch64-w64-mingw32 ;;
    arm64ec) triple=arm64ec-w64-mingw32 ;;
  esac
  PATH="$mingw_bin:$PATH" cmake -S "$src" -B "$work/$target" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_TOOLCHAIN_FILE="$src/Data/CMake/toolchain_mingw.cmake" \
    -DMINGW_TRIPLE="$triple" \
    -DCMAKE_INSTALL_LIBDIR=lib/wine/aarch64-windows \
    -DCMAKE_SHARED_LINKER_FLAGS_RELEASE=-Wl,--no-insert-timestamp \
    -DENABLE_LTO=False -DENABLE_ASSERTIONS=False -DENABLE_JEMALLOC_GLIBC_ALLOC=False \
    -DBUILD_TESTING=False -DTUNE_ARCH=generic -DTUNE_CPU=none -DRANGES_NATIVE=OFF \
    -DENABLE_CCACHE=OFF
  PATH="$mingw_bin:$PATH" cmake --build "$work/$target"
done

cmake -S "$src/Source/Windows/UnixLib" -B "$work/unixlib" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_CXX_COMPILER=/usr/bin/clang++ \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_INSTALL_LIBDIR=lib/wine/aarch64-unix
cmake --build "$work/unixlib"

install="$work/install"
rm -rf "$install"
for target in wow64 arm64ec unixlib; do
  cmake --install "$work/$target" --prefix "$install"
done
mkdir -p "$STAGE/lib/wine/aarch64-windows" "$STAGE/lib/wine/aarch64-unix"
for file in aarch64-windows/libwow64fex.dll aarch64-windows/libarm64ecfex.dll \
  aarch64-unix/libwow64fex.so aarch64-unix/libarm64ecfex.so; do
  cp "$install/lib/wine/$file" "$STAGE/lib/wine/$file"
done
cp "$install/lib/wine/aarch64-windows/libarm64ecfex.dll" "$STAGE/lib/wine/aarch64-windows/xtajit64.dll"
cp "$install/lib/wine/aarch64-windows/libwow64fex.dll" "$STAGE/lib/wine/aarch64-windows/xtajit.dll"
