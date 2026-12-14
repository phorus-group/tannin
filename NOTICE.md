# Notice

Tannin is built on the projects below. Each folder of this repository has the licence its code
requires, and each copied file keeps its own notice.

## Code and data in this repository

| Project | Licence | Where Tannin uses it |
|---|---|---|
| [Highball](https://github.com/gauthierpiarrette/highball) | GPL 3.0 | `app` is a modified version of it, as [app/NOTICE.md](app/NOTICE.md) says |
| [highball-db](https://github.com/gauthierpiarrette/highball-db) | CC0 1.0 | The recipes, game files and reports of `compat-data` started from it, and `compat-data/scripts/sync_highball.py` copies its new reports and game files. `compat-data/scripts/ingest_reports.py` is based on its `Scripts/ingest-report.py`, and `.github/ISSUE_TEMPLATE/report.yml` on its report form |
| [Are We Anti-Cheat Yet](https://github.com/AreWeAntiCheatYet/AreWeAntiCheatYet) | MIT | `compat-data/anticheat/`, with its notice in [compat-data/anticheat/LICENSE](compat-data/anticheat/LICENSE) |
| [Mach9](https://github.com/athei/mach9) | zlib | `compatdb` is Mach9's `compatdb`, with its notice in [compatdb/LICENSE.mach9](compatdb/LICENSE.mach9) and the changed files in [compatdb/docs/conventions/02-mach9-notice.md](compatdb/docs/conventions/02-mach9-notice.md) |

## The engine

`engine-build` builds these into the engine, and each engine release has their licence texts in
`share/licenses/` and the source of the LGPL parts on the release page.

| Project | Licence | Where Tannin uses it |
|---|---|---|
| [Wine](https://gitlab.winehq.org/wine/wine) | LGPL 2.1 or later | The engine, from the [wine](https://github.com/phorus-group/wine) fork |
| [CrossOver sources](https://media.codeweavers.com/pub/crossover/source/) of CodeWeavers | LGPL 2.1 or later | The Mac changes in the `wine` fork |
| [winecx](https://github.com/dappermint/winecx) | LGPL 2.1 or later, as changes of Wine | Commits in the `wine` fork |
| [Mach9's Wine](https://github.com/athei/wine) | LGPL 2.1 or later | The bundle and `compatdb` commits of the `wine` fork, and its `arm64` branch |
| [DXMT](https://github.com/3Shain/dxmt) | LGPL 2.1 or later | Direct3D 10 and 11 on Metal, from the [dxmt](https://github.com/phorus-group/dxmt) fork |
| [DXVK](https://github.com/doitsujin/dxvk) | zlib | Direct3D 9 to 11 on Vulkan |
| [MoltenVK](https://github.com/KhronosGroup/MoltenVK) | Apache 2.0 | Vulkan on Metal |
| [LLVM](https://github.com/llvm/llvm-project) | Apache 2.0 with LLVM exception | Linked into DXMT's `winemetal.so` |
| [FEX](https://github.com/FEX-Emu/FEX), with the commits of [Mach9's branch](https://github.com/athei/FEX) | MIT | The x86_64 code of Windows programs in the arm64 engine, from the [FEX](https://github.com/phorus-group/FEX) fork |
| [Mesa](https://gitlab.freedesktop.org/mesa/mesa) | MIT for the core, each file's own licence otherwise | Vulkan and OpenGL on Metal in the arm64 engine, from the [mesa](https://github.com/phorus-group/mesa) fork |
| [Vulkan Loader](https://github.com/KhronosGroup/Vulkan-Loader) | Apache 2.0 | Loads the Vulkan drivers of the arm64 engine |
| [FreeType](https://freetype.org) | FreeType licence or GPL 2.0 or later | Fonts in Wine |
| [GnuTLS](https://www.gnutls.org), with [Nettle](https://www.lysator.liu.se/~nisse/nettle/), [GMP](https://gmplib.org), [libtasn1](https://www.gnu.org/software/libtasn1/) and [libunistring](https://www.gnu.org/software/libunistring/) | LGPL 2.1 or later for GnuTLS and libtasn1, LGPL 3.0 or later or GPL 2.0 or later for the others | TLS in Wine |
| [GStreamer](https://gstreamer.freedesktop.org) with [GLib](https://gitlab.gnome.org/GNOME/glib) | LGPL 2.1 or later | Video and compressed sound in Wine |
| [FFmpeg](https://ffmpeg.org), in [GStreamer's Meson port](https://gitlab.freedesktop.org/gstreamer/meson-ports/ffmpeg) | LGPL 2.1 or later | The decoders for formats that macOS cannot decode, through GStreamer |
| [libffi](https://github.com/libffi/libffi), [PCRE2](https://github.com/PCRE2Project/pcre2) and [proxy-libintl](https://github.com/frida/proxy-libintl) | MIT, BSD 3-Clause and LGPL 2.0 or later | GLib |
| [llvm-mingw](https://github.com/mstorsjo/llvm-mingw) | Apache 2.0 with LLVM exception | The compiler of the Windows half of the arm64 engine, not in the engine |

These libraries are built into the parts above, and their licence texts are in `share/licenses/` of
the engine too.

| Library | Licence | Built into |
|---|---|---|
| libjpeg of the Independent JPEG Group, libpng, zlib, LibTIFF, Little CMS, libxml2, libxslt, JPEG XR, OpenLDAP, GSM, Capstone, ICU, musl, SymCrypt, FAudio, mpg123, FluidSynth, FFmpeg, vkd3d, and LLVM's libc++, libc++abi, libunwind and compiler-rt | Each library's own licence, in `share/licenses/wine-libs/` | Wine's DLLs, from Wine's `libs` folder |
| [DXBCParser](https://github.com/microsoft/D3D12TranslationLayer) of Microsoft | MIT | DXMT's DLLs |
| [libdisplay-info](https://github.com/doitsujin/libdisplay-info) and [dxbc-spirv](https://github.com/doitsujin/dxbc-spirv) | MIT | DXVK's DLLs |
| [SPIRV-Cross](https://github.com/KhronosGroup/SPIRV-Cross) and [SPIRV-Tools](https://github.com/KhronosGroup/SPIRV-Tools) | Apache 2.0 | MoltenVK |
| [cereal](https://github.com/USCiLab/cereal) | BSD 3-Clause | MoltenVK |
| [fmt](https://github.com/fmtlib/fmt), [xxHash](https://github.com/Cyan4973/xxHash), [range-v3](https://github.com/ericniebler/range-v3), [unordered_dense](https://github.com/martinus/unordered_dense), [rpmalloc](https://github.com/FEX-Emu/rpmalloc), [cpp-optparse](https://github.com/Sonicadvance1/cpp-optparse), [tiny-json](https://github.com/rafagafe/tiny-json), Cephes and [SoftFloat](https://github.com/ucb-bar/berkeley-softfloat-3) | Each library's own licence, in `share/licenses/` | FEX |

This software is based in part on the work of the Independent JPEG Group.

Portions of this software are copyright © 2024 The FreeType Project (www.freetype.org). All rights
reserved.

mpg123 is copyright (c) 1995-2020 by Michael Hipp and others, free software under the terms of the
LGPL v2.1.

## The application

| Project | Licence | Where Tannin uses it |
|---|---|---|
| [Sparkle](https://github.com/sparkle-project/Sparkle) | MIT | The updates of the application, in `Tannin.app` |
| [cabextract](https://www.cabextract.org.uk) | GPL 3.0 or later | Unpacks Microsoft's cabinet files for winetricks, in `Tannin.app` |
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) | Apache 2.0 | The `tannin` command line tool, in `Tannin.app` |
| Wine's loader, `loader/main.c` | LGPL 2.1 or later | The WineLoader helper in `Tannin.app`, from `app/spike/wineloader/main.c` |
| [winetricks](https://github.com/Winetricks/winetricks) | LGPL 2.1 or later | Runs Windows runtime installers in a bottle, from an engine that has it |
| [Wine Mono](https://gitlab.winehq.org/mono/wine-mono) and [Wine Gecko](https://gitlab.winehq.org/wine/wine-gecko) | Their own licences | Wine downloads them into a bottle when a program needs .NET or a web view |
| [Legendary](https://github.com/derrod/legendary), [gogdl](https://github.com/Heroic-Games-Launcher/heroic-gogdl) and [comet](https://github.com/imLinguin/comet) | GPL 3.0 | The `tannin` tool downloads them from their releases for the Epic and GOG libraries |

## Forks of Phorus Group

| Fork | Upstream | Licence |
|---|---|---|
| [wine](https://github.com/phorus-group/wine) | Wine | LGPL 2.1 or later |
| [dxmt](https://github.com/phorus-group/dxmt) | DXMT | LGPL 2.1 or later, and MIT for its releases up to `v0.80` |
| [mesa](https://github.com/phorus-group/mesa) | Mesa, with KosmicKrisp by LunarG | MIT for the core, each file's own licence otherwise |
| [FEX](https://github.com/phorus-group/FEX) | FEX, with the commits of [athei/FEX](https://github.com/athei/FEX) | MIT |

## Names

Wine, CrossOver, Steam, Apple, Mac, macOS, Metal and MetalFX are trademarks of their owners.
Tannin is made by Phorus Group. It is not made, sponsored or endorsed by CodeWeavers, Apple, Valve
or any project named in this file, and it uses their names only to say what it is built on and what
it works with.

