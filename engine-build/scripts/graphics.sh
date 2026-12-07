#!/bin/bash
source "$(dirname "$0")/lib.sh"

work="$BUILD/graphics"
rm -rf "$work"
mkdir -p "$work" "$STAGE/lib/wine/x86_64-windows" "$STAGE/lib/wine/i386-windows" \
  "$STAGE/lib/wine/x86_64-unix" "$STAGE/lib/dxvk/x86_64-windows" "$STAGE/lib/dxvk/i386-windows"

tar -xzf "$(fetch dxmt)" -C "$work"
dxmt="$work/$(pin dxmt version)"
cp "$dxmt"/x86_64-windows/*.dll "$STAGE/lib/wine/x86_64-windows/"
cp "$dxmt"/i386-windows/*.dll "$STAGE/lib/wine/i386-windows/"
cp "$dxmt"/x86_64-unix/*.so "$STAGE/lib/wine/x86_64-unix/"

tar -xzf "$(fetch dxvk)" -C "$work"
dxvk="$work/dxvk-$(pin dxvk version | sed 's/^v//')"
cp "$dxvk"/x64/*.dll "$STAGE/lib/dxvk/x86_64-windows/"
cp "$dxvk"/x32/*.dll "$STAGE/lib/dxvk/i386-windows/"

tar -xf "$(fetch moltenvk)" -C "$work"
cp "$work/MoltenVK/MoltenVK/dynamic/dylib/macOS/libMoltenVK.dylib" "$STAGE/lib/"
