#!/bin/bash
source "$(dirname "$0")/lib.sh"

packages=()
while IFS= read -r package; do packages+=("$package"); done < <(jq -r '.brew[]' "$PINS")
pythons=()
while IFS= read -r formula; do pythons+=("$formula"); done < <(brew deps --union --formula "${packages[@]}" | grep '^python@' || true)
if [ "${#pythons[@]}" -gt 0 ]; then
  brew install --overwrite "${pythons[@]}"
fi
brew install "${packages[@]}"
