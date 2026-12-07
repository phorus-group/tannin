#!/bin/bash
source "$(dirname "$0")/lib.sh"

version="$(engine_version)"
out="$BUILD/sources"
history="$BUILD/src/wine-history"
commit="$(pin wine commit)"
source_url="${WINE_SOURCE:-$(pin wine url)}"
exclude=(':(exclude).github' ':(exclude)AGENTS.md')

rm -rf "$out"
mkdir -p "$out/patches"
if [ ! -d "$history/.git" ]; then
  git clone -q --filter=blob:none --no-checkout "$source_url" "$history"
fi
git -C "$history" fetch -q --tags "$source_url" "$commit"
base="$(git -C "$history" describe --tags --abbrev=0 --match 'wine-*' "$commit")"

git -C "$history" archive --format=tar --prefix="wine-$commit/" "$commit" -- . "${exclude[@]}" \
  | xz -T0 > "$out/wine-$commit-source.tar.xz"
git -C "$history" diff "$base" "$commit" -- . "${exclude[@]}" | xz -T0 > "$out/wine-changes-since-$base.diff.xz"
git -C "$history" format-patch -q --no-merges -o "$out/patches" "$base..$commit" -- . "${exclude[@]}"
tar -cJf "$out/wine-patches-since-$base.tar.xz" -C "$out" patches
rm -rf "$out/patches"

{
  echo "| File | Last change |"
  echo "|---|---|"
  git -C "$history" diff --name-only "$base" "$commit" -- . "${exclude[@]}" | while IFS= read -r file; do
    echo "| \`$file\` | $(git -C "$history" log -1 --format=%as "$commit" -- "$file") |"
  done
} > "$out/changed-files.md"
tar -cJf "$out/wine-changed-files.tar.xz" -C "$out" changed-files.md
rm "$out/changed-files.md"

"$ENGINE_DIR/scripts/licences.sh" "$out/licences"
tar -cJf "$out/licences.tar.xz" -C "$out" licences
rm -rf "$out/licences"

{
  echo "# Sources of tannin engine $version"
  echo
  echo "| Component | Version or commit | SHA-256 of the download | Licence | Source |"
  echo "|---|---|---|---|---|"
  echo "| wine | \`$commit\`, on upstream \`$base\` | | $(pin wine licence) | \`wine-$commit-source.tar.xz\` in this release, $(pin wine url) |"
  for name in $(jq -r 'to_entries[] | select(.value.kind? == "archive" and .value.in_engine == true) | .key' "$PINS"); do
    echo "| $name | $(pin "$name" version) | \`$(pin "$name" sha256)\` | $(pin "$name" licence) | $(pin "$name" url) |"
  done
  echo
  echo "\`wine-changes-since-$base.diff.xz\` has every change of the fork against upstream Wine $base,"
  echo "\`wine-patches-since-$base.tar.xz\` the commits on top of it with their authors and dates, and"
  echo "\`wine-changed-files.tar.xz\` each changed file with the date of its last change."
  echo "\`licences.tar.xz\` has the licence texts of the components."
} > "$out/SOURCES.md"
ls -1 "$out"
