# Build order

## Rules

- `make package` runs `wine`, then `graphics`, then the packing. Each step is a script under
  `scripts/` that the `Makefile` calls.
- Wine is built by the fork's `.github/scripts/build-macos.sh`, for x86_64 with
  `--enable-archs=i386,x86_64` and mingw-w64 gcc for its Windows half.
- The x86_64 engine builds on an Intel runner, `macos-26-intel`, without Rosetta.
- The arm64 engine builds Wine from the `arm64` branch of the fork with `--enable-archs=arm64ec,aarch64,i386`
  and llvm-mingw for its Windows half, and FEX with llvm-mingw, on Apple silicon with macOS 27.
  `make package-arm64` runs `vulkan`, then `wine` against its Vulkan loader, then `graphics`, `fex` and
  `compatdb`, then the packing.
- DXMT is built from the pinned commit of the `dxmt` fork, against the Wine install tree in
  `build/stage`, with LLVM 15.0.7, for x86_64 and i386 in the Intel engine and as ARM64X in the
  arm64 one. Its files go into the tree `lib/wine/dxgi/dxmt/`, and Wine's own
  `d3d10core`, `d3d11` and `dxgi` stay in `lib/wine/<arch>-windows/`. `winemetal.dll` is also copied
  into `lib/wine/<arch>-windows/`, because Wine loads a builtin from a prepended tree only when the
  prefix has its placeholder. DXVK goes into `lib/dxvk/`.
- Scripts run with the `bash` 3.2 of macOS and use options that BSD and GNU tools share.
- The toolchain, Wine and DXMT come from their release files when `pins.json` gives one for the
  architecture. `FROM_SOURCE` runs the build script of the part's own repository, the one its
  release runs, so a part from a release file and a part built here have the same options.
