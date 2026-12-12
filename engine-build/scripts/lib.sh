#!/bin/bash
set -euo pipefail

ENGINE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="${BUILD:-$ENGINE_DIR/build}"
DOWNLOADS="$BUILD/downloads"
STAGE="$BUILD/stage"
DIST="$BUILD/dist"
ARCH="${ARCH:-x86_64}"
PINS="${PINS:-$ENGINE_DIR/pins.json}"
FROM_SOURCE="${FROM_SOURCE:-}"
export ENGINE_DIR BUILD DOWNLOADS STAGE DIST ARCH PINS FROM_SOURCE

WINE_PIN=wine
[ "$ARCH" = arm64 ] && WINE_PIN=wine-arm64

pin() {
  jq -r --arg name "$1" --arg field "$2" '.[$name][$field] // empty' "$PINS"
}

engine_version() {
  if [ -n "${ENGINE_VERSION:-}" ]; then
    echo "$ENGINE_VERSION"
  elif [ "${GITHUB_EVENT_NAME:-}" = release ]; then
    local tag="${GITHUB_REF_NAME#v}"
    echo "${tag%-*}"
  else
    git -C "$ENGINE_DIR" describe --tags --match 'v*' --always 2>/dev/null || echo dev
  fi
}

fetch() {
  download "$(pin "$1" url)" "$(pin "$1" sha256)"
}

download() {
  local url="$1" sha="$2" file actual
  file="$DOWNLOADS/$(basename "$url")"
  mkdir -p "$DOWNLOADS"
  if [ ! -f "$file" ]; then
    curl -fsSL --retry 3 -o "$file.part" "$url"
    mv "$file.part" "$file"
  fi
  actual="$(shasum -a 256 "$file" | cut -d' ' -f1)"
  if [ "$actual" != "$sha" ]; then
    echo "SHA-256 of $file is $actual, pins.json has $sha" >&2
    exit 1
  fi
  echo "$file"
}

release_field() {
  jq -r --arg name "$1" --arg arch "$ARCH" --arg field "$2" '.[$name].release[$arch][$field] // empty' "$PINS"
}

from_source() {
  case " $FROM_SOURCE " in
    *" all "* | *" $1 "*) return 0 ;;
  esac
  [ -z "$(release_field "$1" url)" ]
}

unpack_release() {
  local name="$1" url sha dir
  url="$(release_field "$name" url)"
  sha="$(release_field "$name" sha256)"
  dir="$BUILD/release/$name-$ARCH"
  if [ ! -f "$dir/.sha256-$sha" ]; then
    local file piece piece_sha
    file="$(download "$url" "$sha")"
    rm -rf "$dir"
    mkdir -p "$dir"
    if [ "$name" = toolchain ]; then
      while read -r piece piece_sha; do
        tar -xJf "$(download "${url%/*}/$piece" "$piece_sha")" -C "$dir"
      done < <(jq -r '.pieces[] | "\(.file) \(.sha256)"' "$file")
      cp "$file" "$dir/toolchain.json"
    else
      tar -xJf "$file" -C "$dir"
    fi
    touch "$dir/.sha256-$sha"
  fi
  echo "$dir"
}

check_release_commit() {
  local name="$1" dir="$2" built
  built="$(jq -r .commit "$dir/release.json")"
  if [ "$built" != "$(pin "$name" commit)" ]; then
    echo "error: the $name release file was built from $built, pins.json has $(pin "$name" commit)" >&2
    exit 1
  fi
}

checkout_pin() {
  local name="$1" src="$BUILD/src/$1" commit url
  commit="${2:-$(pin "$name" commit)}"
  url="${3:-$(pin "$name" url)}"
  if [ ! -d "$src/.git" ]; then
    mkdir -p "$src"
    git -C "$src" init -q
  fi
  git -C "$src" fetch -q --depth 1 "$url" "$commit"
  git -C "$src" checkout -q --force "$commit"
  echo "$src"
}

toolchain() {
  local dir src
  if from_source toolchain; then
    src="$(checkout_pin toolchain "${TOOLCHAIN_COMMIT:-}" "${TOOLCHAIN_SOURCE:-}")"
    dir="$src/build/toolchain-$ARCH"
    [ -f "$dir/.installed" ] && { echo "$dir"; return 0; }
    make -C "$src" toolchain >&2
  else
    dir="$(unpack_release toolchain)"
    [ -f "$dir/.installed" ] && { echo "$dir"; return 0; }
  fi
  "$dir/install.sh" >&2
  touch "$dir/.installed"
  echo "$dir"
}

all_pins() {
  local file="$BUILD/pins-all-$ARCH.json"
  if [ "$PINS" = "$file" ]; then
    echo "$file"
    return 0
  fi
  jq --slurpfile tool "$(toolchain)/pins.json" --argjson parts "$(jq -c '.toolchain.engine_parts' "$PINS")" \
    '. + ($tool[0] | with_entries(select(.key as $k | $parts | index($k))) | map_values(. + {in_engine: true}))' \
    "$PINS" > "$file"
  echo "$file"
}

source_dir() {
  if from_source "$1"; then
    echo "$BUILD/src/$1"
  else
    checkout_pin "$1"
  fi
}

mask_home() {
  local home_mask
  home_mask="/$(printf '%*s' $((${#HOME} - 1)) '' | tr ' ' '_')"
  { grep -rla "$HOME" "$1" || true; } | while read -r file; do
    HOME_PATH="$HOME" HOME_MASK="$home_mask" perl -pi -e 's/\Q$ENV{HOME_PATH}\E/$ENV{HOME_MASK}/g' "$file"
    if file -b "$file" | grep -q '^Mach-O'; then
      codesign -f -s - "$file" 2> /dev/null
    fi
  done
}

llvm_mingw() {
  echo "${LLVM_MINGW_PATH:-$(toolchain)/llvm-mingw}"
}

mark_builtin() {
  local file="$1" lfanew
  lfanew=$(od -An -tu4 -j 60 -N 4 "$file" | tr -d ' ')
  if [ "$lfanew" -lt 81 ]; then
    echo "error: $file has its PE header at $lfanew, too close to fit Wine's builtin marker" >&2
    exit 1
  fi
  printf 'Wine builtin DLL\0' | dd of="$file" bs=1 seek=64 conv=notrunc 2> /dev/null
}

dxvk_trees() {
  local dxvk="$1" pe64="$2" dir src file family
  rm -rf "$STAGE/lib/wine/dxgi/dxvk" "$STAGE/lib/wine/d3d9/dxvk"
  for dir in "$pe64" i386-windows; do
    src="$dxvk/x64"
    [ "$dir" = i386-windows ] && src="$dxvk/x32"
    mkdir -p "$STAGE/lib/wine/dxgi/dxvk/$dir"
    for file in dxgi d3d11 d3d10core d3d9; do
      [ -f "$src/$file.dll" ] || continue
      family=dxgi
      [ "$file" = d3d9 ] && family=d3d9
      mkdir -p "$STAGE/lib/wine/$family/dxvk/$dir"
      cp "$src/$file.dll" "$STAGE/lib/wine/$family/dxvk/$dir/$file.dll"
      mark_builtin "$STAGE/lib/wine/$family/dxvk/$dir/$file.dll"
    done
  done
}
