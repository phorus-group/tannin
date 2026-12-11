#!/bin/bash
source "$(dirname "$0")/lib.sh"

if ! from_source "$WINE_PIN" && { [ "$ARCH" = arm64 ] || ! from_source dxmt; } && ! from_source build-tools; then
  echo "Wine, DXMT and the build tools come from release files, no Homebrew packages needed"
  exit 0
fi

if ! from_source build-tools; then
  dir="$(unpack_release build-tools)/brew"
  cellar="$(brew --cellar)"
  prefix="$(brew --prefix)"
  while read -r formula version keg_only; do
    [ -e "$prefix/opt/$formula" ] && continue
    mkdir -p "$cellar/$formula" "$prefix/opt"
    tar -xJf "$dir/$formula-$version.tar.xz" -C "$cellar/$formula"
    if [ "$keg_only" = true ]; then
      ln -sfn "../Cellar/$formula/$version" "$prefix/opt/$formula"
    else
      brew link --overwrite "$formula"
    fi
  done < "$dir/formulae.txt"
  exit 0
fi

packages=()
while IFS= read -r package; do packages+=("$package"); done < <(jq -r '.brew[]' "$PINS")
pythons=()
while IFS= read -r formula; do pythons+=("$formula"); done < <(brew deps --union --formula "${packages[@]}" | grep '^python@' || true)
if [ "${#pythons[@]}" -gt 0 ]; then
  brew install --overwrite "${pythons[@]}"
fi
brew install "${packages[@]}"
