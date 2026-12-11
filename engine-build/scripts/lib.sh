#!/bin/bash
set -euo pipefail

ENGINE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="${BUILD:-$ENGINE_DIR/build}"
DOWNLOADS="$BUILD/downloads"
STAGE="$BUILD/stage"
DIST="$BUILD/dist"
ARCH="${ARCH:-x86_64}"
PINS="$ENGINE_DIR/pins.json"
export ENGINE_DIR BUILD DOWNLOADS STAGE DIST ARCH PINS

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
    git -C "$ENGINE_DIR" describe --tags --always 2>/dev/null || echo dev
  fi
}

fetch() {
  local name="$1" url sha file actual
  url="$(pin "$name" url)"
  sha="$(pin "$name" sha256)"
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

llvm_mingw() {
  local dir="${LLVM_MINGW_PATH:-$BUILD/llvm-mingw}"
  if [ ! -x "$dir/bin/clang" ]; then
    mkdir -p "$dir"
    tar -xJf "$(fetch llvm-mingw)" -C "$dir" --strip-components 1
  fi
  echo "$dir"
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
