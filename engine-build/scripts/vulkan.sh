#!/bin/bash
# Builds the Khronos Vulkan loader and Mesa's KosmicKrisp driver for the arm64 engine, into
# $BUILD/vulkan/install. wine.sh builds the arm64 Wine against this loader, and graphics.sh copies
# the loader, KosmicKrisp and MoltenVK into the engine with one driver file each.
source "$(dirname "$0")/lib.sh"

work="$BUILD/vulkan"
install="$work/install"
mkdir -p "$work"

checkout() {
  local name="$1" src="$BUILD/src/$1" commit
  commit="$(pin "$name" commit)"
  if [ ! -d "$src/.git" ]; then
    mkdir -p "$src"
    git -C "$src" init -q
  fi
  git -C "$src" fetch -q --depth 1 "${2:-$(pin "$name" url)}" "$commit"
  git -C "$src" checkout -q --force "$commit"
  echo "$src"
}

loader="$(checkout vulkan-loader)"
cmake -S "$loader" -B "$work/loader" -G Ninja -DCMAKE_BUILD_TYPE=Release -DUPDATE_DEPS=ON \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=26.0 -DBUILD_TESTS=OFF \
  -DCMAKE_INSTALL_PREFIX="$install" -DCMAKE_INSTALL_NAME_DIR=@rpath \
  -DCMAKE_C_FLAGS="-ffile-prefix-map=$HOME=/home" -DCMAKE_CXX_FLAGS="-ffile-prefix-map=$HOME=/home"
cmake --build "$work/loader"
cmake --install "$work/loader"
[ "${VULKAN_LOADER_ONLY:-}" = 1 ] && exit 0

mesa="$(checkout mesa "${MESA_SOURCE:-}")"
if [ ! -x "$work/venv/bin/python3" ]; then
  python3 -m venv "$work/venv"
  "$work/venv/bin/pip" install -q mako packaging pyyaml
fi
export PATH="$work/venv/bin:$PATH"
llvm_config="${LLVM_CONFIG:-$(brew --prefix llvm)/bin/llvm-config}"
cat > "$work/native.txt" <<NATIVE
[binaries]
llvm-config = '$llvm_config'
NATIVE
if [ ! -f "$work/mesa/build.ninja" ]; then
  meson setup "$work/mesa" "$mesa" --native-file "$work/native.txt" --prefix "$install" \
    -Dbuildtype=release -Dplatforms=macos -Dvulkan-drivers=kosmickrisp -Dgallium-drivers= \
    -Dopengl=false -Dzstd=disabled -Dbuild-tests=false -Dprefer_static=true \
    -Dc_args="-ffile-prefix-map=$HOME=/home" -Dcpp_args="-ffile-prefix-map=$HOME=/home"
fi
meson compile -C "$work/mesa"
meson install -C "$work/mesa"

# The driver links Homebrew's SPIRV-Tools and, with some LLVM builds, its LLVM by absolute path.
# Each such library goes beside the driver and the driver names it by @loader_path.
driver="$install/lib/libvulkan_kosmickrisp.dylib"
install_name_tool -id @rpath/libvulkan_kosmickrisp.dylib "$driver"
otool -L "$driver" | awk 'NR > 1 {print $1}' | { grep '^/opt/homebrew/' || true; } | while read -r dep; do
  name="$(basename "$dep")"
  cp -f "$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$dep")" "$install/lib/$name"
  chmod u+w "$install/lib/$name"
  install_name_tool -id "@rpath/$name" "$install/lib/$name"
  install_name_tool -change "$dep" "@loader_path/$name" "$driver"
done
codesign -f -s - "$install/lib"/*.dylib
