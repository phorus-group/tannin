#!/bin/bash
source "$(dirname "$0")/lib.sh"

if ! from_source "$WINE_PIN"; then
  release="$(unpack_release "$WINE_PIN")"
  check_release_commit "$WINE_PIN" "$release"
  rm -rf "$STAGE"
  mkdir -p "$STAGE"
  (cd "$release/stage" && tar -cf - .) | tar -xf - -C "$STAGE"
  exit 0
fi

src="$(checkout_pin "$WINE_PIN" "${WINE_COMMIT:-}" "${WINE_SOURCE:-}")"
toolchain="$(toolchain)"
TOOLCHAIN="$toolchain" WINE_SRC="$src" BUILD_DIR="$BUILD/obj/wine-$ARCH" DESTDIR="$STAGE" \
  "$src/.github/scripts/build-macos.sh"
