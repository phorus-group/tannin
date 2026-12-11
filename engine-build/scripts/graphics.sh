#!/bin/bash
source "$(dirname "$0")/lib.sh"

work="$BUILD/graphics"
rm -rf "$work"
mkdir -p "$work"

if [ "$ARCH" = arm64 ]; then
  mkdir -p "$STAGE/lib/dxvk/aarch64-windows" "$STAGE/lib/dxvk/i386-windows" "$STAGE/share/vulkan/icd.d"
  tar -xzf "$(fetch dxvk)" -C "$work"
  dxvk="$work/dxvk-$(pin dxvk version | sed 's/^v//')"
  cp "$dxvk"/x64/*.dll "$STAGE/lib/dxvk/aarch64-windows/"
  cp "$dxvk"/x32/*.dll "$STAGE/lib/dxvk/i386-windows/"
  dxvk_trees "$dxvk" aarch64-windows
  vulkan="$BUILD/vulkan/install/lib"
  cp -P "$vulkan"/libvulkan*.dylib "$vulkan/libSPIRV-Tools.dylib" "$STAGE/lib/"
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

dxmt="$work/dxmt"
if from_source dxmt; then
  src="$BUILD/src/dxmt"
  commit="${DXMT_COMMIT:-$(pin dxmt commit)}"
  if [ ! -d "$src/.git" ]; then
    mkdir -p "$src"
    git -C "$src" init -q
  fi
  git -C "$src" fetch -q --depth 1 "${DXMT_SOURCE:-$(pin dxmt url)}" "$commit"
  git -C "$src" checkout -q --force "$commit"
  git -C "$src" submodule update -q --init --depth 1

  build_tools
  llvm="${LLVM_PATH:-$BUILD/llvm-$ARCH}"
  "$ENGINE_DIR/scripts/llvm.sh" "$llvm"

  native="$work/native-$ARCH.txt"
  cat > "$native" <<NATIVE
[binaries]
c = ['clang', '-arch', '$ARCH', '-ffile-prefix-map=$HOME=/home']
cpp = ['clang++', '-arch', '$ARCH', '-ffile-prefix-map=$HOME=/home']
objc = ['clang', '-arch', '$ARCH', '-ffile-prefix-map=$HOME=/home']
objcpp = ['clang++', '-arch', '$ARCH', '-ffile-prefix-map=$HOME=/home']
NATIVE

  for cross in build-win64.txt build-win32.txt; do
    meson setup "$work/${cross%.txt}" "$src" --cross-file "$src/$cross" --native-file "$native" \
      -Dnative_llvm_path="$llvm" -Dwine_install_path="$STAGE" \
      --buildtype release --strip --prefix "$dxmt"
    meson compile -C "$work/${cross%.txt}"
    meson install -C "$work/${cross%.txt}"
  done
else
  release="$(unpack_release dxmt)"
  check_release_commit dxmt "$release"
  wine_commit="$(jq -r .wine_commit "$release/release.json")"
  if [ "$wine_commit" != "$(pin wine commit)" ]; then
    echo "error: the dxmt release file was built against Wine $wine_commit, pins.json has $(pin wine commit)" >&2
    exit 1
  fi
  dxmt="$release/dxmt"
fi

tree="$STAGE/lib/wine/dxgi/dxmt"
rm -rf "$tree"
mkdir -p "$tree"
for dir in x86_64-windows i386-windows x86_64-unix; do
  mkdir -p "$tree/$dir"
  find "$dxmt/$dir" -type f ! -name '*.a' -exec cp {} "$tree/$dir/" \;
done
for dir in x86_64-windows i386-windows; do
  cp "$tree/$dir/winemetal.dll" "$STAGE/lib/wine/$dir/winemetal.dll"
done

tar -xzf "$(fetch dxvk)" -C "$work"
dxvk="$work/dxvk-$(pin dxvk version | sed 's/^v//')"
cp "$dxvk"/x64/*.dll "$STAGE/lib/dxvk/x86_64-windows/"
cp "$dxvk"/x32/*.dll "$STAGE/lib/dxvk/i386-windows/"
tar -xzf "$(fetch dxvk-macos)" -C "$work"
dxvk_trees "$work/dxvk-macOS-async-$(pin dxvk-macos version)" x86_64-windows

tar -xf "$(fetch moltenvk)" -C "$work"
cp "$work/MoltenVK/MoltenVK/dynamic/dylib/macOS/libMoltenVK.dylib" "$STAGE/lib/"
