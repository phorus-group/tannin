#!/bin/bash
source "$(dirname "$0")/lib.sh"

ntdll="$BUILD/obj/wine-$ARCH/dlls/ntdll/ntdll.so"
MACOSX_DEPLOYMENT_TARGET="$(otool -l "$ntdll" | awk '/LC_BUILD_VERSION/ { found = 1 } found && $1 == "minos" { print $2; exit }')"
export MACOSX_DEPLOYMENT_TARGET

case "$ARCH" in
  x86_64) machine=x86_64 name=cxcompatdb.so ;;
  arm64) machine=aarch64 name=compatdb.so ;;
esac
target="$machine-apple-darwin"

crate="$ENGINE_DIR/../compatdb"
cargo build --release --locked --manifest-path "$crate/Cargo.toml" --target "$target"
mkdir -p "$STAGE/lib/wine/$machine-unix"
cp "$crate/target/$target/release/libcompatdb.dylib" "$STAGE/lib/wine/$machine-unix/$name"
