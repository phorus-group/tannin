#!/bin/zsh
# Build dist/Tannin.dmg from dist/Tannin.app: the designed drag-to-Applications window
# (Scripts/dmg-stage.sh) on a compressed read-only image, with the app icon as the volume icon.
# Usage: Scripts/make-dmg.sh    (prints the image's path on its last line)
set -euo pipefail
cd "$(dirname "$0")/.."
# A Tannin volume left mounted by an earlier run aborted two releases; eject it instead.
if [ -e /Volumes/Tannin ]; then echo "ejecting a mounted Tannin volume" >&2; hdiutil detach /Volumes/Tannin -force >/dev/null 2>&1 || { echo "could not eject /Volumes/Tannin" >&2; exit 1; }; fi

DMG=dist/Tannin.dmg
WORK=dist/dmg-work
rm -rf "$WORK" "$DMG"; mkdir -p "$WORK"
Scripts/dmg-stage.sh "$WORK/stage"
[ -L "$WORK/stage/Applications" ] || { echo "the staged image has no Applications link" >&2; exit 1; }
[ -f "$WORK/stage/.DS_Store" ] || { echo "the staged image has no window layout; Scripts/dmg/DS_Store is missing" >&2; exit 1; }

# Read-write first: the custom-icon flag lives on the mounted volume's root folder and cannot
# be set through -srcfolder. -nobrowse keeps Finder out of it. Then convert to the compressed
# read-only image users download.
hdiutil create -volname "Tannin" -srcfolder "$WORK/stage" -format UDRW -ov "$WORK/rw.dmg" -quiet
hdiutil attach -readwrite -noverify -noautoopen -nobrowse "$WORK/rw.dmg" -quiet
test -d /Volumes/Tannin || { echo "image did not mount at /Volumes/Tannin" >&2; exit 1; }
SetFile -a C /Volumes/Tannin
sync
hdiutil detach /Volumes/Tannin -quiet
hdiutil convert "$WORK/rw.dmg" -format UDZO -imagekey zlib-level=9 -o "$DMG" -quiet
rm -rf "$WORK"
echo "built $DMG ($(du -h "$DMG" | cut -f1))" >&2
echo "$DMG"
