#!/bin/bash
# Builds the Khronos Vulkan loader and takes Mesa's KosmicKrisp driver and its OpenGL, libEGL with Zink, from the mesa release file,
# or from the mesa fork's build script, into $BUILD/vulkan/install for the arm64 engine. graphics.sh
# copies the loader, KosmicKrisp and MoltenVK into the engine with one driver file each.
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

if from_source mesa; then
  src="$(checkout mesa "${MESA_SOURCE:-}")"
  rm -rf "$work/mesa-install"
  MESA_SRC="$src" BUILD_DIR="$work/mesa" DESTDIR="$work/mesa-install" "$src/.github/scripts/build-macos.sh"
  tree="$work/mesa-install"
else
  release="$(unpack_release mesa)"
  check_release_commit mesa "$release"
  tree="$release/stage"
fi
rm -f "$install"/lib/libgallium-*.dylib
cp -f "$tree/lib/libvulkan_kosmickrisp.dylib" "$tree/lib/libEGL.1.dylib" "$tree"/lib/libgallium-*.dylib "$install/lib/"
