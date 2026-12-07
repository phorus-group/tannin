#!/bin/bash
source "$(dirname "$0")/lib.sh"

packages=()
while IFS= read -r package; do packages+=("$package"); done < <(jq -r '.brew[]' "$PINS")
brew install "${packages[@]}"
