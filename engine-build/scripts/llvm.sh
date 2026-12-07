#!/bin/bash
source "$(dirname "$0")/lib.sh"

prefix="$1"
src="$BUILD/src/llvm"
if [ -f "$prefix/lib/libLLVMCore.a" ]; then
  exit 0
fi
if [ ! -d "$src/.git" ]; then
  mkdir -p "$src"
  git -C "$src" init -q
fi
git -C "$src" fetch -q --depth 1 "$(pin llvm url)" "$(pin llvm commit)"
git -C "$src" checkout -q --force "$(pin llvm commit)"
cmake -B "$BUILD/obj/llvm-$ARCH" -S "$src/llvm" \
  -DCMAKE_INSTALL_PREFIX="$prefix" \
  -DCMAKE_OSX_ARCHITECTURES="$ARCH" \
  -DLLVM_HOST_TRIPLE="$ARCH-apple-darwin" \
  -DLLVM_ENABLE_ASSERTIONS=On \
  -DLLVM_ENABLE_ZSTD=Off \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_FLAGS="-D_LIBCPP_KEEP_TRANSITIVE_INCLUDES_LLVM23" \
  -DLLVM_TARGETS_TO_BUILD="" \
  -DLLVM_BUILD_TOOLS=Off \
  -DLLVM_INCLUDE_BENCHMARKS=Off \
  -DLLVM_VERSION_PRINTER_SHOW_HOST_TARGET_INFO=Off \
  -G Ninja
cmake --build "$BUILD/obj/llvm-$ARCH"
cmake --install "$BUILD/obj/llvm-$ARCH"
