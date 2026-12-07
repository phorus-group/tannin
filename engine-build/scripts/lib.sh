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
