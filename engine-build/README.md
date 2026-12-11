# engine-build

[![GitHub license](https://img.shields.io/badge/license-LGPL%202.1%20or%20later-blue.svg?style=flat)](LICENSE)

Build scripts of the Tannin engine, Wine with its graphics layers, for x86_64.

---

## Table of contents

- [What the engine contains](#what-the-engine-contains)
- [Pins](#pins)
- [Building](#building)
- [Release files of the parts](#release-files-of-the-parts)
- [Release contents](#release-contents)
- [LGPL duties](#lgpl-duties)
- [Conventions](#conventions)
- [Building and contributing](#building-and-contributing)

---

## What the engine contains

- Wine from the `wine` fork at the commit of `pins.json`, built with i386 and x86_64 code, so it
  runs 32-bit and 64-bit Windows programs.
- DXMT, built from the `dxmt` fork, as the tree `lib/wine/dxgi/dxmt/` with `d3d10core`, `d3d11`,
  `dxgi` and `winemetal` for x86_64 and i386 and `winemetal.so`. compatdb puts the tree first in the
  search path of each process whose rules pick DXMT, which its built-in rule does for every program.
  Wine's own `d3d10core`, `d3d11` and `dxgi` stay in `lib/wine/` for the processes that pick wined3d.
- DXVK in `lib/dxvk/`, and its DLLs stamped as Wine builtins in `lib/wine/dxgi/dxvk/` and
  `lib/wine/d3d9/dxvk/`, where compatdb puts them first in the search path of a process whose rules
  say `dxgi=dxvk` or `d3d9=dxvk`, as Tannin's DXVK mode does.
- MoltenVK as `lib/libMoltenVK.dylib`.
- `compatdb` from `../compatdb`, as `lib/wine/x86_64-unix/cxcompatdb.so`.
- FreeType for Wine's fonts, and GnuTLS with Nettle, GMP, libtasn1 and libunistring for TLS, built
  from their release archives by `scripts/hostlibs.sh` and copied into `lib/`.
- `share/tannin/engine.json` with the version and the pins, `share/tannin/bundle.json` with the
  identifier and entitlements, and `share/licenses/` with the licence texts, the texts of the
  libraries inside Wine, DXMT, DXVK and MoltenVK, and the `NOTICE.md` of the repository.
  `scripts/check-licences.sh` stops the packing when a part is missing its text.

## Pins

`pins.json` names every component with a commit or a release and the SHA-256 of its download. A
download whose SHA-256 differs stops the build.

| Component | Pin | Licence | In the engine |
|---|---|---|---|
| `wine` | Commit of the `wine` fork | LGPL 2.1 or later | Yes |
| `wine-arm64` | Commit of the `arm64` branch of the `wine` fork | LGPL 2.1 or later | Yes, arm64 |
| `dxmt` | Commit of the `dxmt` fork | LGPL 2.1 or later | Yes |
| `llvm` | LLVM 15 release tag, built without targets and linked into `winemetal.so` | Apache 2.0 with LLVM exception | Yes |
| `llvm-mingw` | macOS release, the PE compiler of the arm64 Wine and of FEX | Apache 2.0 with LLVM exception | No |
| `fex` | Commit of the `macos-patched` branch of `athei/FEX` | MIT | Yes, arm64 |
| `dxvk` | Release | zlib | Yes |
| `moltenvk` | macOS release | Apache 2.0 | Yes |
| `vulkan-loader` | Release tag of the Khronos Vulkan loader | Apache 2.0 | Yes, arm64 |
| `mesa` | Commit of the `mesa` fork, built with only its KosmicKrisp Vulkan driver, with SPIRV-Tools beside it | MIT, SPIRV-Tools Apache 2.0 | Yes, arm64 |
| `freetype` | Release archive | FreeType licence or GPL 2.0 or later | Yes |
| `gnutls`, `libtasn1` | Release archives | LGPL 2.1 or later | Yes |
| `gmp`, `nettle`, `libunistring` | Release archives | LGPL 3.0 or later, or GPL 2.0 or later | Yes |
| `winetricks` | Release archive, `src/winetricks` installed as `tools/winetricks` | LGPL 2.1 or later | Yes |
| `cabextract` | Release archive, built into `Tannin.app` by `app/spike/tools/build-cabextract.sh` | GPL 3.0 or later | No, in `Tannin.app` |
| `wine-mono` | Release | GPL, LGPL and MIT X11 per file | No |
| `wine-gecko-x86`, `wine-gecko-x86_64` | Release | Not read | No |

Wine Mono and Wine Gecko have the versions and SHA-256 that Wine's own `dlls/appwiz.cpl/addons.c`
names.

`build-tools`, `wine`, `wine-arm64` and `dxmt` also have a `release` object with the URL and the
SHA-256 of a release file for each architecture, described in
[Release files of the parts](#release-files-of-the-parts).

## Building

The engine builds on an Intel or an Apple silicon Mac with full Xcode and its Metal toolchain,
Homebrew and Cargo:

```bash
make -C engine-build deps package
```

| Target | What it does |
|---|---|
| `deps` | Installs the Homebrew packages of `pins.json` when Wine, DXMT or the build tools are built from source, from the build tools release or else with Homebrew |
| `hostlibs` | Unpacks the host libraries of the build tools release, or builds them from their pinned archives |
| `wine` | Unpacks the Wine release file into `build/stage`, or fetches the pinned Wine commit, runs `configure` with `config/wine-configure-options` and `make`, and installs into `build/stage` |
| `graphics` | Unpacks the DXMT release file, or builds LLVM 15 once and DXMT from the pinned commit with Meson for x86_64 and i386 against the Wine in `build/stage`, downloads DXVK and MoltenVK, checks their SHA-256 and copies all of them into `build/stage` |
| `winetricks` | Downloads the pinned winetricks release, checks its SHA-256 and installs its script as `build/stage/tools/winetricks` |
| `compatdb` | Builds `../compatdb` with Cargo for the deployment target of the built `ntdll.so` and installs it as `lib/wine/x86_64-unix/cxcompatdb.so` |
| `package` | Writes `build/dist/tannin-engine-x86_64-<version>.tar.xz` |
| `fex` | Builds FEX's `libwow64fex.dll` and `libarm64ecfex.dll` with llvm-mingw and their unix libraries, and copies them as `xtajit.dll` and `xtajit64.dll` |
| `vulkan` | Builds the Khronos Vulkan loader and Mesa's KosmicKrisp driver from their pins into `build/vulkan/install`, for the arm64 engine |
| `package-arm64` | Runs `vulkan`, `wine`, `graphics`, `fex` and `compatdb` for arm64 and writes `build/dist/tannin-engine-arm64-<version>.tar.xz` |
| `build-tools` | Builds the Homebrew packages, the host libraries and, for x86_64, LLVM 15, and writes `build/dist/build-tools-<arch>.tar.xz` |
| `wine-release`, `dxmt-release` | Build Wine or DXMT from source and write `build/dist/<name>-<version>-<arch>.tar.xz` with the version of `RELEASE_VERSION` |
| `sources` | Writes the source pack into `build/sources` |
| `install`, `install-sources` | Copy the engine or the source pack to `DESTDIR` |

The arm64 engine builds on an Apple silicon Mac with macOS 27:

```bash
ARCH=arm64 BUILD="$PWD/engine-build/build/arm64" make -C engine-build package-arm64
```

Wine is configured with `config/wine-configure-options-arm64`, which builds its arm64ec, aarch64
and i386 parts, and with `WINE_HIGH_USER_SHARED_DATA`, which lets it run without a
cross-architecture entitlement. The loader is signed ad hoc with `config/arm64-entitlements.plist`.
FEX runs the x86 code: its `libarm64ecfex.dll` is installed as `xtajit64.dll` for 64-bit programs
and its `libwow64fex.dll` as `xtajit.dll` for 32-bit ones. The app refuses an arm64 engine without
both files. compatdb is installed as `lib/wine/aarch64-unix/compatdb.so`. Wine is built against the
Khronos Vulkan loader of the `vulkan` step, so `winevulkan` opens `libvulkan.1.dylib`. The engine
has the loader, KosmicKrisp as `lib/libvulkan_kosmickrisp.dylib` with the `libSPIRV-Tools.dylib`
it needs, MoltenVK as `lib/libMoltenVK.dylib`, one driver file for each in
`share/vulkan/icd.d`, and DXVK in `lib/dxvk/aarch64-windows` and `lib/dxvk/i386-windows`. The app
names one driver file per game in `VK_DRIVER_FILES`. The `vulkan` step needs Homebrew's `llvm`,
`libclc`, `spirv-llvm-translator` and `spirv-tools`, and makes a Python venv with Mako,
`packaging` and PyYAML for Mesa's build. `MESA_SOURCE` points it at a local Mesa clone with the
pinned commit. `LLVM_MINGW_PATH` points
at an unpacked llvm-mingw in place of the pinned download.

The arm64 engine runs 64-bit Windows programs. 32-bit programs need memory below 4 GB, which on
arm64 macOS lies inside the loader's `__PAGEZERO`, and macOS lets a process map there only with
Apple's `com.apple.developer.cross-architecture-support` entitlement, granted through a provisioning
profile and a Developer ID signature. Tannin's loader hands Wine that range only when a test mapping
succeeds, so without the entitlement Wine starts without the low area and 32-bit programs do not
start. Wine Mono's installer is 32-bit, so `wineboot` on this engine runs with `mscoree=`.

`package.sh` strips every Mach-O and then signs each one again, and `wine.app` again with its
entitlement, because macOS kills an arm64 process that loads a library with a broken signature.

`WINE_SOURCE` and `DXMT_SOURCE` point the build at local clones of the forks, which must have the
pinned commits, and `WINE_CONFIGURE_EXTRA` adds
`configure` options, such as `--without-freetype` on a Mac without x86_64 libraries.
Wine Mono is left out of the engine, and a new prefix opens the Wine Mono install window.
`WINEDLLOVERRIDES=mscoree,mshtml=` skips it. `ENGINE_VERSION` sets the version. On a published
release it is the CalVer tag without the `v` and the commit.

## Release files of the parts

The host libraries, LLVM 15, Wine and DXMT take most of the build time and change rarely. They are
built once and published as release files. `make package` downloads the release file of each
part that `pins.json` gives for the architecture, checks its SHA-256 and unpacks it, and builds
from source only the parts without one.

| Part | Release | Made by | Contents |
|---|---|---|---|
| `build-tools` | `build-tools-<hash>` of `phorus-group/tannin` | `.github/workflows/build-tools.yml`, by hand, on a pushed `build-tools-*` tag and on a push to `main` that changes the tools | The Homebrew packages of `pins.json` with their dependencies, the host libraries with their licence files, and LLVM 15 for x86_64 |
| `wine`, `wine-arm64` | `<Wine version>-<CalVer>` of `phorus-group/wine` | Draft Release, then the "Release Build" workflow of the fork on publish | Wine's install tree from the `main` branch for x86_64 and from the `arm64` branch for arm64, its licence files and the commit |
| `dxmt` | `<DXMT version>-<CalVer>` of `phorus-group/dxmt` | Draft Release, then the "Release Build" workflow of the fork on publish | DXMT's install tree for x86_64, its licence files, the commit and the Wine commit it was built against |

The hash of a build tools tag is made by `scripts/build-tools-version.sh` from the pinned tool
versions and the scripts that build them, so a change of either gives a new tag and the same
versions find the existing release. These releases are not marked as the latest release of
`tannin`. A fork release is named by the upstream version in the fork's source, Wine's `VERSION`
file or DXMT's newest upstream tag, and the CalVer that Draft Release makes, such as
`11.23-2026.12.1-<short sha>`.

The build stops when a release file of Wine or DXMT was built from another commit than the one in
`pins.json`, because the source pack is made from that commit, and when the DXMT release file was
built against another Wine commit.

`FROM_SOURCE` builds parts from source even when they have a release file: `all`, or a list of
`build-tools`, `wine`, `wine-arm64` and `dxmt`. The release workflows use it with the same scripts:

```bash
FROM_SOURCE=all make -C engine-build deps package
ARCH=x86_64 make -C engine-build build-tools
FROM_SOURCE=wine WINE_SOURCE=<wine clone> WINE_COMMIT=<commit> RELEASE_VERSION=<tag> make -C engine-build deps wine-release
FROM_SOURCE=dxmt DXMT_SOURCE=<dxmt clone> DXMT_COMMIT=<commit> RELEASE_VERSION=<tag> make -C engine-build deps dxmt-release
```

The arm64 Wine release file is built with `VULKAN_LOADER_ONLY=1 make vulkan wine-release`, which
builds only the Vulkan loader that Wine links against. `PINS` points the scripts at another
`pins.json`.

## Release contents

- `tannin-engine-x86_64-<version>.tar.xz`, signed ad hoc or with the self-signed certificate.
- The source pack: `SOURCES.md`, the Wine and DXMT source at the built commits, every change since the
  upstream tag as one diff and as patches with their authors and dates, the changed files with the
  date of their last change, the pinned source archives of FreeType, GMP, Nettle, GnuTLS,
  libunistring, libtasn1 and winetricks in the engine and of cabextract in `Tannin.app`, and
  `licences.tar.xz`.
- `certificate-sha1.txt` and `SHA256SUMS`.

## LGPL duties

Wine and DXMT are LGPL 2.1 or later, and the other LGPL and GPL components are listed in the pins
table. Each release puts the exact source of all of them, the licence texts and the list of
changed files with dates on the same release page as the engine. The `.github/` folder and
`AGENTS.md` of the fork are left out of the source pack.

## Conventions

- [docs/conventions/01-pins.md](docs/conventions/01-pins.md)
- [docs/conventions/02-build-order.md](docs/conventions/02-build-order.md)
- [docs/conventions/03-source-pack.md](docs/conventions/03-source-pack.md)
- [docs/conventions/04-entitlements.md](docs/conventions/04-entitlements.md)

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md).

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team.
