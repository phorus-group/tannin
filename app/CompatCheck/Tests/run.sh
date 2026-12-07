#!/bin/bash
set -uo pipefail

package="$(cd "$(dirname "$0")/.." && pwd)"
fixtures="$package/Tests/fixtures"
swift build --package-path "$package" || exit 1
check="$(swift build --package-path "$package" --show-bin-path)/compat-check"
failed=0

if ! output="$("$check" "$fixtures/good")"; then
  echo "FAIL good: $output"
  failed=1
fi

for case in "$fixtures"/bad/*/; do
  name="$(basename "$case")"
  expected="$(cat "$case/expected.txt")"
  output="$("$check" "$case")"
  status=$?
  if [ "$status" -ne 1 ]; then
    echo "FAIL $name: exit $status"
    failed=1
  elif [[ "$output" != *"$expected"* ]]; then
    echo "FAIL $name: output has no '$expected'"
    echo "$output"
    failed=1
  else
    echo "ok $name"
  fi
done

exit "$failed"
