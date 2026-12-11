#!/bin/bash
source "$(dirname "$0")/lib.sh"

{
  jq -S '{brew, freetype, gmp, nettle, libunistring, libtasn1, gnutls, llvm}' "$PINS"
  cat "$ENGINE_DIR/scripts/hostlibs.sh" "$ENGINE_DIR/scripts/llvm.sh" "$ENGINE_DIR/scripts/build-tools.sh"
} | shasum -a 256 | cut -c1-12 | sed 's/^/build-tools-/'
