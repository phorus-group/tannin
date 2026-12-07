#!/bin/bash
source "$(dirname "$0")/lib.sh"

version="$(engine_version)"
out="$BUILD/sources"
exclude=(':(exclude).github' ':(exclude)AGENTS.md')

rm -rf "$out"
mkdir -p "$out"

pack_fork() {
  local name="$1" source_url="$2" commit history base
  commit="$(pin "$name" commit)"
  history="$BUILD/src/$name-history"
  if [ ! -d "$history/.git" ]; then
    git clone -q --filter=blob:none --no-checkout "$source_url" "$history"
  fi
  git -C "$history" fetch -q --tags "$source_url" "$commit"
  base="$(git -C "$history" describe --tags --abbrev=0 --match "$(pin "$name" tag_match)" "$commit")"

  git -C "$history" archive --format=tar --prefix="$name-$commit/" "$commit" -- . "${exclude[@]}" \
    | xz -T0 > "$out/$name-$commit-source.tar.xz"
  git -C "$history" diff "$base" "$commit" -- . "${exclude[@]}" | xz -T0 > "$out/$name-changes-since-$base.diff.xz"
  mkdir -p "$out/patches"
  git -C "$history" format-patch -q --no-merges -o "$out/patches" "$base..$commit" -- . "${exclude[@]}"
  tar -cJf "$out/$name-patches-since-$base.tar.xz" -C "$out" patches
  rm -rf "$out/patches"

  {
    echo "| File | Last change |"
    echo "|---|---|"
    git -C "$history" diff --name-only "$base" "$commit" -- . "${exclude[@]}" | while IFS= read -r file; do
      echo "| \`$file\` | $(git -C "$history" log -1 --format=%as "$commit" -- "$file") |"
    done
  } > "$out/changed-files.md"
  tar -cJf "$out/$name-changed-files.tar.xz" -C "$out" changed-files.md
  rm "$out/changed-files.md"
  echo "| $name | \`$commit\`, on upstream \`$base\` | | $(pin "$name" licence) | \`$name-$commit-source.tar.xz\` in this release, $(pin "$name" url) |" >> "$out/rows.md"
}

pack_fork wine "${WINE_SOURCE:-$(pin wine url)}"
pack_fork dxmt "${DXMT_SOURCE:-$(pin dxmt url)}"

for name in $(jq -r 'to_entries[] | select(.value.kind? == "archive" and (.value.in_engine == true or .value.in_app == true) and (.value.licence | test("GPL"))) | .key' "$PINS"); do
  cp "$(fetch "$name")" "$out/$name-$(pin "$name" version)-source.$(basename "$(pin "$name" url)" | sed -E 's/.*\.(tar\.[a-z]+|tgz)$/\1/')"
done

"$ENGINE_DIR/scripts/licences.sh" "$out/licences"
tar -cJf "$out/licences.tar.xz" -C "$out" licences
rm -rf "$out/licences"

{
  echo "# Sources of tannin engine $version"
  echo
  echo "| Component | Version or commit | SHA-256 of the download | Licence | Source |"
  echo "|---|---|---|---|---|"
  cat "$out/rows.md"
  echo "| llvm | \`$(pin llvm ref)\`, \`$(pin llvm commit)\` | | $(pin llvm licence) | $(pin llvm url), linked into \`winemetal.so\` |"
  for name in $(jq -r 'to_entries[] | select(.value.kind? == "archive" and (.value.in_engine == true or .value.in_app == true)) | .key' "$PINS"); do
    source="$(pin "$name" url)"
    if [[ "$(pin "$name" licence)" == *GPL* ]]; then source="\`$(ls "$out" | grep "^$name-$(pin "$name" version)-source\.")\` in this release, $source"; fi
    echo "| $name | $(pin "$name" version) | \`$(pin "$name" sha256)\` | $(pin "$name" licence) | $source |"
  done
  echo
  echo "For wine and dxmt, \`<name>-changes-since-<tag>.diff.xz\` has every change of the fork against"
  echo "the upstream tag, \`<name>-patches-since-<tag>.tar.xz\` the commits on top of it with their"
  echo "authors and dates, and \`<name>-changed-files.tar.xz\` each changed file with the date of its"
  echo "last change. \`licences.tar.xz\` has the licence texts of the components. cabextract is in"
  echo "\`Tannin.app\`, the other components are in the engine."
} > "$out/SOURCES.md"
rm "$out/rows.md"
ls -1 "$out"
