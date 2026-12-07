# Build order

## Rules

- `make package` runs `wine`, then `graphics`, then the packing. Each step is a script under
  `scripts/` that the `Makefile` calls.
- Wine is built for x86_64 with `--enable-archs=i386,x86_64` and mingw-w64 gcc for its Windows half.
- The x86_64 engine builds on an Intel runner, `macos-26-intel`, without Rosetta.
- DXMT's Windows DLLs and `winemetal.so` go into `lib/wine/`, where they take the place of Wine's
  own `d3d10core`, `d3d11` and `dxgi`. DXVK goes into `lib/dxvk/`.
- Scripts run with the `bash` 3.2 of macOS and use options that BSD and GNU tools share.
