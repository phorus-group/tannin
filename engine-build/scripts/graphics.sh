#!/bin/bash
source "$(dirname "$0")/lib.sh"

work="$BUILD/graphics"
rm -rf "$work"
mkdir -p "$work"

dxmt="$work/dxmt"
if from_source dxmt; then
  src="$(checkout_pin dxmt "${DXMT_COMMIT:-}" "${DXMT_SOURCE:-}")"
  git -C "$src" submodule update -q --init --depth 1
  toolchain="$(toolchain)"
  TOOLCHAIN="$toolchain" WINE="$STAGE" DXMT_SRC="$src" BUILD_DIR="$work/dxmt-build" DESTDIR="$dxmt" \
    "$src/.github/scripts/build-macos.sh"
else
  release="$(unpack_release dxmt)"
  check_release_commit dxmt "$release"
  wine_commit="$(jq -r .wine_commit "$release/release.json")"
  if [ "$wine_commit" != "$(pin "$WINE_PIN" commit)" ]; then
    echo "error: the dxmt release file was built against Wine $wine_commit, pins.json has $(pin "$WINE_PIN" commit)" >&2
    exit 1
  fi
  dxmt="$release/dxmt"
fi

dxmt_tree() {
  local tree="$STAGE/lib/wine/dxgi/dxmt" dir
  rm -rf "$tree"
  for dir in "$@"; do
    mkdir -p "$tree/$dir"
    find "$dxmt/$dir" -type f ! -name '*.a' -exec cp {} "$tree/$dir/" \;
    case "$dir" in
      *-windows) cp "$tree/$dir/winemetal.dll" "$STAGE/lib/wine/$dir/winemetal.dll" ;;
    esac
  done
}

if [ "$ARCH" = arm64 ]; then
  dxmt_tree aarch64-windows aarch64-unix
  mkdir -p "$STAGE/lib/dxvk/aarch64-windows" "$STAGE/lib/dxvk/i386-windows" "$STAGE/share/vulkan/icd.d"
  tar -xzf "$(fetch dxvk)" -C "$work"
  dxvk="$work/dxvk-$(pin dxvk version | sed 's/^v//')"
  cp "$dxvk"/x64/*.dll "$STAGE/lib/dxvk/aarch64-windows/"
  cp "$dxvk"/x32/*.dll "$STAGE/lib/dxvk/i386-windows/"
  dxvk_trees "$dxvk" aarch64-windows
  vulkan="$BUILD/vulkan/install/lib"
  cp -P "$vulkan"/libvulkan*.dylib "$vulkan/libEGL.1.dylib" "$vulkan"/libgallium-*.dylib "$STAGE/lib/"
  tar -xf "$(fetch moltenvk)" -C "$work"
  cp "$work/MoltenVK/MoltenVK/dynamic/dylib/macOS/libMoltenVK.dylib" "$STAGE/lib/"
  icd() {
    jq -n --arg lib "../../../lib/$2" --arg api "$3" --argjson portability "$4" \
      '{file_format_version: "1.0.1", ICD: ({library_path: $lib, api_version: $api} + if $portability then {is_portability_driver: true} else {} end)}' \
      > "$STAGE/share/vulkan/icd.d/$1"
  }
  icd kosmickrisp_icd.json libvulkan_kosmickrisp.dylib 1.4.363 false
  icd moltenvk_icd.json libMoltenVK.dylib 1.4.0 true
  exit 0
fi

mkdir -p "$STAGE/lib/dxvk/x86_64-windows" "$STAGE/lib/dxvk/i386-windows"

dxmt_tree x86_64-windows i386-windows x86_64-unix

tar -xzf "$(fetch dxvk)" -C "$work"
dxvk="$work/dxvk-$(pin dxvk version | sed 's/^v//')"
cp "$dxvk"/x64/*.dll "$STAGE/lib/dxvk/x86_64-windows/"
cp "$dxvk"/x32/*.dll "$STAGE/lib/dxvk/i386-windows/"
tar -xzf "$(fetch dxvk-macos)" -C "$work"
dxvk_trees "$work/dxvk-macOS-async-$(pin dxvk-macos version)" x86_64-windows

tar -xf "$(fetch moltenvk)" -C "$work"
cp "$work/MoltenVK/MoltenVK/dynamic/dylib/macOS/libMoltenVK.dylib" "$STAGE/lib/"
