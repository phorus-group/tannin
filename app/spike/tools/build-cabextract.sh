#!/bin/bash
# Builds cabextract (GPL-3.0-or-later, https://www.cabextract.org.uk) from its pinned source
# tarball for the app bundle. winetricks needs it to unpack Microsoft's cabinet installers,
# the core fonts among them, and macOS does not ship it (TANNINCITE#96). Output: spike/tools/cabextract.
set -euo pipefail
cd "$(dirname "$0")"
PINS=../../../engine-build/pins.json
VERSION=$(jq -r .cabextract.version "$PINS")
SHA=$(jq -r .cabextract.sha256 "$PINS")
URL=$(jq -r .cabextract.url "$PINS")
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
curl -fsSL --retry 3 --max-time 120 -o "$WORK/src.tar.gz" "$URL"
echo "$SHA  $WORK/src.tar.gz" | shasum -a 256 -c - >/dev/null || { echo "cabextract $VERSION: $URL does not match $SHA" >&2; exit 1; }
tar -xzf "$WORK/src.tar.gz" -C "$WORK"
cd "$WORK/cabextract-$VERSION"
CFLAGS="-O2 -arch arm64 -arch x86_64" ./configure --prefix="$WORK/out" >/dev/null
make -j4 >/dev/null
cp cabextract "$OLDPWD/cabextract"
cd "$OLDPWD"
cp "$WORK/cabextract-$VERSION/COPYING" cabextract.LICENSE
ls -la cabextract | awk '{print $5, $9}'; ./cabextract --version | head -1
