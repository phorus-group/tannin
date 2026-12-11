# Pins

## Rules

- Every component of the engine is in `pins.json`, with a commit for a git source or a release URL
  and the SHA-256 of the download for an archive.
- A pin moves in its own pull request, with the new SHA-256 computed by `shasum -a 256` on the
  downloaded file.
- A component whose code Phorus Group changes moves from its upstream pin to a fork of its own.
- `in_engine` says whether the component is packed into the engine archive. The source pack lists
  the components with `in_engine` set.
- Wine Mono and Wine Gecko keep the versions and SHA-256 of Wine's `dlls/appwiz.cpl/addons.c` at the
  pinned Wine commit.
- A part with a release file has a `release` object with one URL and SHA-256 for each architecture.
  The commit of a fork pin is the commit its release file was built from, and its `tag` the tag of
  that release.
- The host libraries and LLVM are pinned in `phorus-group/wine-macos-toolchain`, and the `toolchain`
  pin names its release. `engine_parts` lists the parts of the toolchain the engine ships.
