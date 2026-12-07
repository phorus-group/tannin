#!/bin/bash
source "$(dirname "$0")/lib.sh"

work="$BUILD/winetricks"
rm -rf "$work"
mkdir -p "$work" "$STAGE/tools"
tar -xzf "$(fetch winetricks)" -C "$work" --strip-components 1
install -m 755 "$work/src/winetricks" "$STAGE/tools/winetricks"
