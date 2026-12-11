#!/bin/bash
source "$(dirname "$0")/lib.sh"

src="$BUILD/src/wine"
obj="$BUILD/obj/wine-$ARCH"
pin_name="$WINE_PIN"
options_file="$ENGINE_DIR/config/wine-configure-options"
if [ "$ARCH" = arm64 ]; then
  options_file="$ENGINE_DIR/config/wine-configure-options-arm64"
fi

if ! from_source "$pin_name"; then
  release="$(unpack_release "$pin_name")"
  check_release_commit "$pin_name" "$release"
  rm -rf "$STAGE"
  mkdir -p "$STAGE"
  (cd "$release/stage" && tar -cf - .) | tar -xf - -C "$STAGE"
  exit 0
fi

commit="${WINE_COMMIT:-$(pin "$pin_name" commit)}"
source_url="${WINE_SOURCE:-$(pin "$pin_name" url)}"

if [ ! -d "$src/.git" ]; then
  mkdir -p "$src"
  git -C "$src" init -q
fi
git -C "$src" fetch -q --depth 1 "$source_url" "$commit"
git -C "$src" checkout -q --force "$commit"

options=()
while IFS= read -r option; do
  [ -n "$option" ] && options+=("$option")
done < "$options_file"
read -r -a extra <<< "${WINE_CONFIGURE_EXTRA:-}"

moltenvk="$BUILD/moltenvk"
rm -rf "$moltenvk"
mkdir -p "$moltenvk"
tar -xf "$(fetch moltenvk)" -C "$moltenvk"
export CPPFLAGS="-I$moltenvk/MoltenVK/MoltenVK/include ${CPPFLAGS:-}"
export LDFLAGS="-L$moltenvk/MoltenVK/MoltenVK/dynamic/dylib/macOS ${LDFLAGS:-}"

hostlibs="$BUILD/hostlibs-$ARCH"
export PKG_CONFIG_PATH="$hostlibs/lib/pkgconfig"
export CPPFLAGS="-I$hostlibs/include $CPPFLAGS"
export LDFLAGS="-L$hostlibs/lib -Wl,-rpath,$hostlibs/lib $LDFLAGS"

export CFLAGS="${CFLAGS:--g -O2} -ffile-prefix-map=$HOME=/home"
export CROSSCFLAGS="${CROSSCFLAGS:--g -O2} -ffile-prefix-map=$HOME=/home"

bison_dir="$(brew --prefix bison 2>/dev/null)/bin"
export PATH="$bison_dir:$PATH"

if [ "$ARCH" = arm64 ]; then
  vulkan="$BUILD/vulkan/install"
  export LDFLAGS="-L$vulkan/lib $LDFLAGS"
  options+=("--with-mingw=$(llvm_mingw)/bin/clang")
  export CPPFLAGS="-DWINE_HIGH_USER_SHARED_DATA $CPPFLAGS"
  export CROSSCFLAGS="-O2 -DWINE_HIGH_USER_SHARED_DATA -ffile-prefix-map=$HOME=/home"
fi

mkdir -p "$obj"
cd "$obj"
if [ ! -f Makefile ]; then
  CC="clang -arch $ARCH" CXX="clang++ -arch $ARCH" "$src/configure" --prefix=/ \
    "${options[@]}" ${extra[@]+"${extra[@]}"}
fi
make -j"$(sysctl -n hw.ncpu)"
rm -rf "$STAGE"
make install DESTDIR="$STAGE"
{ grep -rl "$BUILD/" "$STAGE/include" 2> /dev/null || true; } | while read -r file; do
  sed -i '' "s|$BUILD/src/wine/||g; s|$BUILD/obj/wine-$ARCH/||g" "$file"
done
if [ "$ARCH" = arm64 ]; then
  codesign -f -s - --entitlements "$ENGINE_DIR/config/arm64-entitlements.plist" \
    "$STAGE/lib/wine/aarch64-unix/wine.app"
fi
