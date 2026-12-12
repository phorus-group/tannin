#!/bin/zsh
# Assemble dist/Tannin.app from the SwiftPM build.
# Usage: Scripts/make-app.sh [debug|release] [version]
# Signs with Developer ID when available (hardened runtime); notarizes + staples when a
# notarytool keychain profile named "tannin" exists.
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG="${1:-release}"
VERSION="${2:-0.0.0-dev}"
FEED_URL="https://github.com/phorus-group/tannin/releases/latest/download/appcast.xml"
ED_PUBLIC_KEY="${SPARKLE_PUBLIC_KEY:-}"
if [ "$CONFIG" = release ] && [ -z "$ED_PUBLIC_KEY" ]; then
  echo "error: a release build needs SPARKLE_PUBLIC_KEY, the public key of the update feed" >&2
  exit 1
fi

# SwiftPM's Bundle.module accessor looks for the resource bundle next to the executable or at the
# absolute build path of the machine that compiled it, never under Contents/Resources, so an app
# that reads it runs on the builder's Mac and crashes at launch everywhere else (PR #230,
# 2026-10-01). App resources go through Bundle.main, from the files this script copies.
if grep -rq "Bundle\.module" Sources/TanninApp; then echo "error: Sources/TanninApp reads Bundle.module; use Bundle.main and copy the file here" >&2; exit 1; fi
# The SDK goes into the link by hand. SwiftPM's build links without an SDK version, so the binary
# records its deployment target as its SDK, and macOS 26 and later then draw the app in their
# compatibility look with a separate solid toolbar.
SDK_VERSION=$(xcrun --show-sdk-version)
ARCHS=(--arch arm64 --arch x86_64)
swift build -c "$CONFIG" "${ARCHS[@]}" --product TanninApp \
  -Xlinker -platform_version -Xlinker macos -Xlinker 27.0 -Xlinker "$SDK_VERSION"
swift build -c "$CONFIG" "${ARCHS[@]}" --product tannin
APP=dist/Tannin.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks" "$APP/Contents/Helpers"
BIN_DIR=$(swift build -c "$CONFIG" "${ARCHS[@]}" --show-bin-path)
cp "$BIN_DIR/TanninApp" "$APP/Contents/MacOS/Tannin"
# The command line tool, for frontends such as ES-DE. Not in Contents/MacOS, where tannin and
# Tannin are one file on a case-insensitive disk.
cp "$BIN_DIR/tannin" "$APP/Contents/Helpers/tannin"
[ "$(lipo -archs "$APP/Contents/MacOS/Tannin")" = "x86_64 arm64" ] || { echo "error: Tannin is not universal: $(lipo -archs "$APP/Contents/MacOS/Tannin")" >&2; exit 1; }
# A release that records an SDK older than 26 looks like a different app on macOS 26 and later.
LINKED_SDK=$(otool -l "$APP/Contents/MacOS/Tannin" | awk '/LC_BUILD_VERSION/{f=1} f && $1=="sdk"{print $2; exit}')
echo "linked SDK: ${LINKED_SDK:-none} (Xcode SDK $SDK_VERSION)"
if [ "$CONFIG" = release ] && [ "${LINKED_SDK%%.*}" -lt 26 ] 2>/dev/null; then
  echo "error: the app records SDK $LINKED_SDK; macOS 26 and later would draw it in their compatibility look" >&2; exit 1
fi

# Sparkle framework (SwiftPM artifact) — embedded, rpath is baked into the binary.
SPARKLE_FW=$(ls -d .build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-*/Sparkle.framework | head -1)
cp -R "$SPARKLE_FW" "$APP/Contents/Frameworks/"

# Tannin's signed Wine loader for the arm64 engines (WineLoaderHelper.swift, private/notes/
# rosetta-transition-plan.md): a helper bundle, app.tannin.WineLoader, whose one binary is built
# from spike/wineloader. Apple's cross-architecture entitlement is restricted, so the bundle carries
# the Developer ID provisioning profile from private/signing (gitignored; the account holder made it
# in the developer portal on 2026-10-04, it expires 2044-09-29) and is signed with the entitlements
# below. An arm64 engine points its `wine` at this binary; nothing is ever copied into the bundle.
# The loader links with -x86_64_layout_emulation, which only Xcode 26.4's linker knows. A release
# needs it; a debug build on an older Xcode goes on without the helper, which only an arm64 engine
# would use.
# The games category is what lets macOS Game Mode engage: gamepolicyd labels a process a game from
# its bundle's LSApplicationCategoryType (labelReason=appStoreCategory) and enables the mode while a
# labeled process has input focus. A bare Wine loader is never labeled, and these exact keys without
# the category were not either; with it, a child Wine process started through an engine symlink was
# (an x86_64 loader in a bundle with these keys, M3 Pro, macOS 15.5, 2026-10-13).
HELPER="$APP/Contents/Helpers/WineLoader.app"
HAVE_LOADER=1
if ! spike/wineloader/build.sh >/dev/null 2>dist/wineloader-build.err; then
  if [ "$CONFIG" = release ]; then
    cat dist/wineloader-build.err >&2
    echo "error: the Wine loader helper did not build; a release needs Xcode 26.4 or later" >&2; exit 1
  fi
  echo "note: the Wine loader helper did not build ($(grep -m1 -i 'error\|unknown' dist/wineloader-build.err || echo 'see dist/wineloader-build.err')), so this debug build has none; it needs Xcode 26.4 or later"
  HAVE_LOADER=
fi
if [ -n "$HAVE_LOADER" ]; then
mkdir -p "$HELPER/Contents/MacOS"
cp .build/wineloader/wine "$HELPER/Contents/MacOS/wine"
cat > "$HELPER/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>app.tannin.WineLoader</string>
  <key>CFBundleExecutable</key><string>wine</string>
  <key>CFBundleName</key><string>Tannin Wine Loader</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundleVersion</key><string>${VERSION}</string>
  <key>LSBackgroundOnly</key><true/>
  <key>LSMinimumSystemVersion</key><string>27.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.games</string>
</dict></plist>
PLIST
LOADER_PROFILE=private/signing/Tannin_Wine_Loader_Developer_ID.provisionprofile
if [ -f "$LOADER_PROFILE" ]; then
  cp "$LOADER_PROFILE" "$HELPER/Contents/embedded.provisionprofile"
else
  echo "note: no $LOADER_PROFILE, the Wine loader helper is signed without its entitlements"
fi
fi   # HAVE_LOADER
cat > dist/wineloader.entitlements <<'ENTITLEMENTS'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>com.apple.developer.cross-architecture-support</key><true/>
  <key>com.apple.security.cs.allow-jit</key><true/>
  <key>com.apple.security.cs.disable-library-validation</key><true/>
  <key>com.apple.security.cs.allow-dyld-environment-variables</key><true/>
  <key>com.apple.security.cs.allow-unsigned-executable-memory</key><true/>
</dict></plist>
ENTITLEMENTS

write_engine_manifest() {
  jq -n --arg url "$1" --arg sha "$2" --arg id "x64-$3" --arg version "tannin engine $3" \
    '{id: $id, displayName: $version, arch: "x86_64", minMacOS: "27.0", requires: ["rosetta2"],
      components: {wine: {kind: "engine", url: $url, sha256: $sha, license: "LGPL-2.1-or-later", extract: {into: "engine"}, version: $version}}}' \
    > "$APP/Contents/Resources/engine-manifest.json"
}
if [ -n "${ENGINE_URL:-}" ]; then
  name="$(basename "$ENGINE_URL" .tar.xz)"
  write_engine_manifest "$ENGINE_URL" "${ENGINE_SHA256:-}" "${name#tannin-engine-x86_64-}"
elif [ -n "${ENGINE_ARCHIVE:-}" ]; then
  archive="$(cd "$(dirname "$ENGINE_ARCHIVE")" && pwd)/$(basename "$ENGINE_ARCHIVE")"
  sha="$(shasum -a 256 "$archive" | cut -d' ' -f1)"
  name="$(basename "$archive" .tar.xz)"
  write_engine_manifest "file://$archive" "$sha" "${name#tannin-engine-x86_64-}"
else
  newest=$(print -l ../engine-build/build/dist/tannin-engine-x86_64-*.tar.xz(N) | sort -V | tail -1)
  if [ -n "$newest" ]; then
    archive="$(cd "$(dirname "$newest")" && pwd)/$(basename "$newest")"
    echo "engine: $archive, the newest in ../engine-build/build/dist"
    write_engine_manifest "file://$archive" "$(shasum -a 256 "$archive" | cut -d' ' -f1)" "$(basename "$archive" .tar.xz | sed 's/^tannin-engine-x86_64-//')"
  elif [ "$CONFIG" = release ]; then
    echo "error: a release build needs ENGINE_URL and ENGINE_SHA256, ENGINE_ARCHIVE, or an engine built in ../engine-build/build/dist" >&2; exit 1
  else
    echo "note: no engine given or found in ../engine-build/build/dist. Setup in this debug app can't install an engine."
    cp spike/engine-manifest.json "$APP/Contents/Resources/engine-manifest.json"
  fi
fi
arm64_archive="${ENGINE_ARM64_ARCHIVE:-$(print -l ../engine-build/build/arm64/dist/tannin-engine-arm64-*.tar.xz(N) | sort -V | tail -1)}"
if [ -n "${ENGINE_ARM64_URL:-}" ] || [ -n "$arm64_archive" ]; then
  if [ -n "${ENGINE_ARM64_URL:-}" ]; then
    url="$ENGINE_ARM64_URL"; sha="${ENGINE_ARM64_SHA256:-}"
  else
    arm64_archive="$(cd "$(dirname "$arm64_archive")" && pwd)/$(basename "$arm64_archive")"
    url="file://$arm64_archive"; sha="$(shasum -a 256 "$arm64_archive" | cut -d' ' -f1)"
  fi
  version="$(basename "$url" .tar.xz | sed 's/^tannin-engine-arm64-//')"
  echo "arm64 engine: $url"
  jq -n --arg url "$url" --arg sha "$sha" --arg id "arm64-$version" --arg version "tannin engine arm64 $version" \
    '{id: $id, displayName: $version, arch: "arm64", minMacOS: "27.0", direct3D9: "wined3d",
      components: {wine: {kind: "engine", url: $url, sha256: $sha, license: "LGPL-2.1-or-later", extract: {into: "engine"}, version: $version}}}' \
    > "$APP/Contents/Resources/engine-manifest-arm64.json"
fi
engine_sha="$(jq -r '.components.wine.sha256' "$APP/Contents/Resources/engine-manifest.json")"
if [ "${GITHUB_EVENT_NAME:-}" = release ] && ! [[ "$engine_sha" =~ ^[0-9a-f]{64}$ && "$engine_sha" =~ [1-9a-f] ]]; then
  echo "error: the engine manifest has the SHA-256 '$engine_sha'; a release needs ENGINE_URL and ENGINE_SHA256 of the released engine" >&2; exit 1
fi
arm64_sha="$(jq -r '.components.wine.sha256' "$APP/Contents/Resources/engine-manifest-arm64.json" 2>/dev/null || true)"
if [ "${GITHUB_EVENT_NAME:-}" = release ] && ! [[ "$arm64_sha" =~ ^[0-9a-f]{64}$ && "$arm64_sha" =~ [1-9a-f] ]]; then
  echo "error: the arm64 engine manifest has the SHA-256 '$arm64_sha'; a release needs ENGINE_ARM64_URL and ENGINE_ARM64_SHA256 of the released arm64 engine" >&2; exit 1
fi
# cabextract for winetricks, which the core fonts tweak needs, built from its pinned source by spike/tools/build-cabextract.sh, GPL-3.0-or-later, licence shipped beside it.
spike/tools/build-cabextract.sh >/dev/null 2>&1 || { echo "error: could not build cabextract (spike/tools/build-cabextract.sh)" >&2; exit 1; }
mkdir -p "$APP/Contents/Resources/tools"
cp spike/tools/cabextract "$APP/Contents/Resources/tools/cabextract"
cp spike/tools/cabextract.LICENSE "$APP/Contents/Resources/tools/cabextract.LICENSE"
# A stand-in for `lipo -archs`, which winetricks uses to ask which Wine it runs. macOS's own lipo
# needs Xcode's tools and an accepted Xcode licence. The stand-in reads the Mach-O header.
cp spike/tools/lipo "$APP/Contents/Resources/tools/lipo"
RECIPES="../compat-data/recipes"
[ -d "$RECIPES" ] || { echo "error: $RECIPES not found, run from app/ in the tannin repository" >&2; exit 1; }
echo "database: $(git -C "$(dirname "$RECIPES")" log -1 --format='%h %cs %s' 2>/dev/null | cut -c1-80)"
for f in "$RECIPES"/launchers/*.json "$RECIPES"/games/*.json "$RECIPES"/tweaks/*.json; do cp "$f" "$APP/Contents/Resources/"; done
DBDIR="$(dirname "$RECIPES")/games"
[ -d "$DBDIR" ] || DBDIR="$(dirname "$RECIPES")/db/games"
if [ -d "$DBDIR" ]; then mkdir -p "$APP/Contents/Resources/db-games"; cp "$DBDIR"/*.json "$APP/Contents/Resources/db-games/"; fi
mkdir -p "$APP/Contents/Resources/licenses"
cp LICENSE "$APP/Contents/Resources/licenses/LICENSE"
cp NOTICE.md "$APP/Contents/Resources/licenses/NOTICE.md"
cp ../NOTICE.md "$APP/Contents/Resources/licenses/tannin-NOTICE.md"
for identity in $(jq -r '.pins[].identity' Package.resolved); do
  checkout=$(find .build/checkouts -maxdepth 1 -iname "$identity" | head -1)
  licence=$(ls "$checkout"/LICENSE* 2>/dev/null | head -1)
  if [ -n "$licence" ]; then cp "$licence" "$APP/Contents/Resources/licenses/$(basename "$checkout")-LICENSE"; fi
done
if [ -d "$HELPER" ]; then cp ../engine-build/LICENSE "$APP/Contents/Resources/licenses/WineLoader-LICENSE"; fi
cp ../compat-data/LICENSE "$APP/Contents/Resources/licenses/compat-data-LICENSE"
Scripts/check-licences.sh "$APP"

# App icon: Resources/AppIcon.icon is the icon in Icon Composer's format, a gradient fill with the
# drop and play triangle layers. actool compiles it into Assets.car (CFBundleIconName). AppIcon.icns
# (CFBundleIconFile) and the 512 px AppIcon.png are renders of the compiled icon, for an actool that
# cannot read .icon files and for the views that draw the icon themselves. A release needs Assets.car.
cp Resources/AppIcon.icns Resources/AppIcon.png "$APP/Contents/Resources/"
ICONTMP=$(mktemp -d)
if xcrun actool "$PWD/Resources/AppIcon.icon" --compile "$ICONTMP" --platform macosx --minimum-deployment-target 27.0 \
     --app-icon AppIcon --output-partial-info-plist "$ICONTMP/partial.plist" >"$ICONTMP/actool.log" 2>&1 && [ -f "$ICONTMP/Assets.car" ]; then
  cp "$ICONTMP/Assets.car" "$APP/Contents/Resources/"
elif [ "$CONFIG" = release ]; then
  cat "$ICONTMP/actool.log" >&2; rm -rf "$ICONTMP"
  echo "error: actool could not compile Resources/AppIcon.icon; a release needs Xcode 26 or later" >&2; exit 1
else
  echo "note: actool could not compile Resources/AppIcon.icon, so this debug build has only the flat icns; it needs Xcode 26 or later"
fi
rm -rf "$ICONTMP"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>Tannin</string>
  <key>CFBundleIdentifier</key><string>app.tannin.Tannin</string>
  <key>CFBundleName</key><string>Tannin</string>
  <key>CFBundleDisplayName</key><string>Tannin</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundleVersion</key><string>${VERSION}</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIconName</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>27.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>SUFeedURL</key><string>${FEED_URL}</string>
  <key>SUPublicEDKey</key><string>${ED_PUBLIC_KEY}</string>
  <key>SUEnableAutomaticChecks</key><true/>
  <key>SUScheduledCheckInterval</key><integer>86400</integer>
  <key>SUAutomaticallyUpdate</key><true/>
  <key>SUAllowsAutomaticUpdates</key><true/>
  <key>SUEnableInstallerLauncherService</key><false/>
  <key>CFBundleURLTypes</key>
  <array><dict>
    <key>CFBundleURLName</key><string>Tannin play link</string>
    <key>CFBundleURLSchemes</key><array><string>tannin</string></array>
  </dict></array>
  <key>CFBundleDocumentTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeName</key><string>Windows program</string>
      <key>CFBundleTypeRole</key><string>Viewer</string>
      <key>LSHandlerRank</key><string>Default</string>
      <key>LSItemContentTypes</key><array><string>com.microsoft.windows-executable</string></array>
    </dict>
    <dict>
      <key>CFBundleTypeName</key><string>Windows installer or batch file</string>
      <key>CFBundleTypeRole</key><string>Viewer</string>
      <key>LSHandlerRank</key><string>Alternate</string>
      <key>CFBundleTypeExtensions</key><array><string>msi</string><string>bat</string></array>
    </dict>
  </array>
  <key>NSDocumentsFolderUsageDescription</key><string>Many Windows games keep their saves in Documents.</string>
  <key>NSDesktopFolderUsageDescription</key><string>A Windows program wants to open files on your Desktop.</string>
  <key>NSDownloadsFolderUsageDescription</key><string>A Windows program wants to open files in Downloads.</string>
  <key>NSLocalNetworkUsageDescription</key><string>Steam and some games look for other players and devices on your network. macOS asks the first time one does.</string>
  <key>NSMicrophoneUsageDescription</key><string>Windows games and apps running in a bottle need the microphone for voice chat and recording. macOS asks the first time one uses it.</string>
</dict></plist>
PLIST

COPYRIGHT_TEXT=$(python3 Scripts/copy-from-design.py --copyright)
plutil -insert NSHumanReadableCopyright -string "$COPYRIGHT_TEXT" "$APP/Contents/Info.plist"

# Hardened-runtime entitlements: Wine processes are children of the app, so TCC attributes
# their device access to Tannin — without audio-input declared, macOS silently denies the
# microphone to every game and never shows a prompt (user report, 2026-08-25).
cat > dist/entitlements.plist <<'ENTITLEMENTS'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>com.apple.security.device.audio-input</key><true/>
</dict></plist>
ENTITLEMENTS

IDENTITY=$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Developer ID Application/{print $2; exit}')
if [ -n "$IDENTITY" ]; then
  # The XPC services exist on every Sparkle 2 build; a signing failure here must stop the build.
  # With the errors swallowed, one transient failure left Installer.xpc ad-hoc signed and the
  # notary rejected the whole app (2026-09-17, 0.9.25's first attempt).
  for xpc in Downloader Installer; do
    codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/XPCServices/$xpc.xpc"
  done
  codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/Autoupdate"
  codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/Updater.app"
  codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP/Contents/Frameworks/Sparkle.framework"
  # Bundled command-line tools are Mach-O executables too: notarization rejects them unsigned
  # (cabextract, 2026-09-14: "not signed with a valid Developer ID", no hardened runtime).
  codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP/Contents/Helpers/tannin"
  for tool in "$APP"/Contents/Resources/tools/*; do
    case "$tool" in *.LICENSE|*/lipo) ;; *) codesign --force --options runtime --timestamp -s "$IDENTITY" "$tool" ;; esac
  done
  # The Wine loader helper: its restricted entitlement is only honoured next to the profile, and a
  # binary claiming it without one is killed at exec, so without the profile it is signed plain.
  if [ ! -d "$HELPER" ]; then
    :   # a debug build on an Xcode too old to link the helper has none to sign
  elif [ -f "$HELPER/Contents/embedded.provisionprofile" ]; then
    codesign --force --options runtime --timestamp --entitlements dist/wineloader.entitlements -s "$IDENTITY" "$HELPER"
  else
    codesign --force --options runtime --timestamp -s "$IDENTITY" "$HELPER"
  fi
  codesign --force --options runtime --timestamp --entitlements dist/entitlements.plist -s "$IDENTITY" "$APP"
else
  codesign --force --deep -s - "$APP"
fi
codesign -dv "$APP" 2>&1 | grep -E "Authority=Developer|flags" | head -2 || true

# Notarize + staple when credentials are stored (xcrun notarytool store-credentials tannin ...).
# Only a release build is notarized: a debug or e2e bundle is ad-hoc signed and stapling it can
# fail (error 73, 2026-09-13), and it should never look shippable anyway.
# The probe talks to Apple, so its failure is not always a missing profile: an expired developer
# agreement answers 403 here too (2026-10-01), and the old message sent us looking for credentials.
NOTARY_PROBE=""
[ "$CONFIG" = release ] && NOTARY_PROBE=$(xcrun notarytool history --keychain-profile tannin 2>&1 >/dev/null) && NOTARY_OK=1 || NOTARY_OK=0
if [ "$CONFIG" = release ] && [ "$NOTARY_OK" = 1 ]; then
  echo "notarizing…"
  ditto -c -k --keepParent "$APP" dist/Tannin-notarize.zip
  xcrun notarytool submit dist/Tannin-notarize.zip --keychain-profile tannin --wait
  xcrun stapler staple "$APP"
  rm dist/Tannin-notarize.zip
  echo "notarized and stapled"
else
  echo "note: no notarytool profile 'tannin', the application is not notarized"
fi
echo "built $APP ($VERSION)"
