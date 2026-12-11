#!/bin/bash
source "$(dirname "$0")/lib.sh"

if ! from_source build-tools; then
  build_tools
  exit 0
fi

prefix="$BUILD/hostlibs-$ARCH"
work="$BUILD/hostlibs-src"
host="$ARCH-apple-darwin"
[ "$ARCH" = arm64 ] && host=aarch64-apple-darwin
export CC="clang -arch $ARCH" CXX="clang++ -arch $ARCH"
export CFLAGS="-O2 -mmacosx-version-min=11.0" LDFLAGS="-L$prefix/lib -Wl,-headerpad_max_install_names"
export CPPFLAGS="-I$prefix/include" PKG_CONFIG_PATH="$prefix/lib/pkgconfig" PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig"

build() {
  local name="$1"; shift
  local done="$prefix/.done-$name-$(pin "$name" version)"
  [ -f "$done" ] && return 0
  rm -rf "${work:?}/$name"
  mkdir -p "$work/$name"
  tar -xf "$(fetch "$name")" -C "$work/$name" --strip-components 1
  (cd "$work/$name" && ./configure --prefix="$prefix" --host="$host" --disable-static "$@" && make -j"$(sysctl -n hw.ncpu)" && make install)
  touch "$done"
}

mkdir -p "$prefix" "$work"
build freetype --without-harfbuzz --without-png --without-brotli --without-bzip2 --with-zlib=yes
build gmp --enable-cxx=no
build nettle --disable-documentation --disable-openssl
build libunistring
build libtasn1 --disable-doc
build gnutls --without-p11-kit --without-idn \
  --without-brotli --without-zstd --without-tpm --without-tpm2 --disable-doc --disable-tests --disable-tools \
  --disable-cxx --disable-nls --disable-guile

for lib in "$prefix"/lib/*.dylib; do
  [ -L "$lib" ] && continue
  install_name_tool -id "@rpath/$(basename "$lib")" "$lib"
  for dep in $(otool -L "$lib" | awk 'NR > 1 {print $1}' | grep "^$prefix/lib/"); do
    install_name_tool -change "$dep" "@loader_path/$(basename "$dep")" "$lib"
  done
done
