#!/bin/bash
source "$(dirname "$0")/lib.sh"

src="$BUILD/src/wine"
obj="$BUILD/obj/wine-$ARCH"
commit="$(pin wine commit)"
source_url="${WINE_SOURCE:-$(pin wine url)}"

if [ ! -d "$src/.git" ]; then
  mkdir -p "$src"
  git -C "$src" init -q
fi
git -C "$src" fetch -q --depth 1 "$source_url" "$commit"
git -C "$src" checkout -q --force "$commit"

options=()
while IFS= read -r option; do
  [ -n "$option" ] && options+=("$option")
done < "$ENGINE_DIR/config/wine-configure-options"
read -r -a extra <<< "${WINE_CONFIGURE_EXTRA:-}"

bison_dir="$(brew --prefix bison 2>/dev/null)/bin"
export PATH="$bison_dir:$PATH"

mkdir -p "$obj"
cd "$obj"
if [ ! -f Makefile ]; then
  CC="clang -arch $ARCH" CXX="clang++ -arch $ARCH" "$src/configure" --prefix=/ \
    "${options[@]}" ${extra[@]+"${extra[@]}"}
fi
make -j"$(sysctl -n hw.ncpu)"
rm -rf "$STAGE"
make install DESTDIR="$STAGE"
