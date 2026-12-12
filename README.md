# Tannin

[![Root license](https://img.shields.io/badge/root-Apache%20License%202.0-blue.svg?style=flat)](LICENSE)
[![app license](https://img.shields.io/badge/app-GPL%203.0-blue.svg?style=flat)](app/LICENSE)
[![engine-build license](https://img.shields.io/badge/engine--build-LGPL%202.1%20or%20later-blue.svg?style=flat)](engine-build/LICENSE)
[![compatdb license](https://img.shields.io/badge/compatdb-zlib-blue.svg?style=flat)](compatdb/LICENSE)
[![compat-data license](https://img.shields.io/badge/compat--data-CC0%201.0-blue.svg?style=flat)](compat-data/LICENSE)
[![tests license](https://img.shields.io/badge/tests-GPL%203.0-blue.svg?style=flat)](tests/LICENSE)
[![codecov](https://codecov.io/gh/phorus-group/tannin/branch/main/graph/badge.svg)](https://codecov.io/gh/phorus-group/tannin)

Free and open source Mac application for Windows games, built on Wine. It installs its own Wine
engine and the Windows Steam client, shows which games of the Steam library run, and starts them,
also to play online with friends who are on Windows.

### Notes

> The project will run a vulnerability analysis pipeline regularly.
> Any vulnerabilities found will be fixed as soon as possible.

> The project dependencies will be regularly updated by [Renovate](https://github.com/phorus-group/renovate).

---

## Table of contents

- [What Tannin does](#what-tannin-does)
- [Getting started](#getting-started)
  - [Installing](#installing)
  - [The first start](#the-first-start)
  - [Playing a game](#playing-a-game)
- [How it works](#how-it-works)
  - [The engine](#the-engine)
  - [Two engines](#two-engines)
  - [Bottles](#bottles)
  - [Graphics](#graphics)
  - [Settings for one game](#settings-for-one-game)
  - [Which games run](#which-games-run)
- [Not supported](#not-supported)
- [What is in this repository](#what-is-in-this-repository)
- [Licences](#licences)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

***

## What Tannin does

- Checks Rosetta on Apple silicon and the free disk space before setup.
- Downloads the engine, Wine with its graphics layers, and checks its SHA-256 before it unpacks it.
- Installs the Windows Steam client in a bottle of its own, and waits for the Steam sign-in.
- Lists the games of the Steam account with their cover, whether they run, and their anti-cheat.
- Starts a game alone, or with the Steam window open to play with friends.
- Runs games on the Intel engine through Rosetta or, on Apple silicon, on the Apple silicon engine.
  Settings chooses the engine for every game and a game's page for one game, and a game on the other
  engine runs in a second Steam bottle that Tannin sets up on the first Play.
- Keeps a 32-bit game on the Intel engine, from the program that Steam starts for it, and says why
  next to the Apple silicon option of its page.
- Chooses the Vulkan driver, KosmicKrisp or MoltenVK, for a game that draws through DXVK on the Apple
  silicon engine.
- Starts Direct3D 10 and 11 games at a lower resolution and upscales them to the full resolution
  of the screen with MetalFX, and calibrates a game on request and keeps MetalFX when the game
  keeps at least 97% of its frame rate with it. Show Progress shows each step of a calibration while it
  runs, and Calibration Details shows every value of the result.
- Runs any Windows program, `.exe`, `.msi` or `.bat`, in a bottle the user makes, and adds the
  program, or the one its installer added, to the library. A double click on an `.exe` in Finder,
  or Open With, Tannin on an `.msi` or `.bat`, opens the file in Add Game.
- Shows on a game's page when the game quit within seconds or did not start, with its log.
- Explains its options with info and warning icons, which show their text when the pointer rests on
  them or on a click.
- Opens a filled-in GitHub issue to report how a game runs, or a problem with its log, and a daily
  workflow adds the game reports to `compat-data`.
- Downloads the newest compatibility list once a day. A setting turns this off.
- Installs a newer engine that comes with an app update and moves the bottles to it, after a copy
  of their saves, Steam accounts and settings.
- Marks games with kernel-level anti-cheat as not supported before they are downloaded.
- Draws a frame around the Dock icon of each Windows program it runs, to tell it apart from a Mac
  app. A setting turns the frame off.
- Names a Windows program in the Dock and the app switcher the way Windows names its taskbar
  button, and gives all the processes of one program one Dock tile.
- Puts an app for each installed game and for Steam in `~/Applications/Tannin`, so they open from
  Spotlight and the Apps view of macOS, with the same frame as in the Dock.
- Can keep running in the menu bar, with or without its Dock icon, with a menu to play the recent
  and installed games and to open Steam.
- Starts at login in the menu bar, without a window or a Dock icon. A setting turns this off.
- Shows a quick tour of its main parts once after setup, and again from the Help menu.
- Updates itself through Sparkle from the GitHub releases: it checks once a day, downloads a new
  version in the background, waits until no game is running, installs it and relaunches, in the
  menu bar when it was there. A setting turns the install off, and the update window then asks.
- Shows its licence in the About window, and Help, Acknowledgements shows the notices of the
  projects it is built on in Finder.

The application also has a command line tool, `tannin`, at `Tannin.app/Contents/Helpers/tannin`,
for bottles, engines, recipes, the Epic and GOG libraries, and starting the library's games from a
frontend. [app/README.md](app/README.md) describes both.

## Getting started

### Installing

Tannin needs macOS 27 or later.

Tannin will not be signed with an Apple Developer ID, and macOS will refuse it on the first start.
These are the steps of Apple's page [Safely open apps on your Mac](https://support.apple.com/en-us/102445).

1. Download the application and open it once. macOS refuses it.
2. Open System Settings, then Privacy & Security, and scroll to Security.
3. Click Open Anyway. The button is there for about an hour after the first try.
4. Enter your login password. The warning appears again. Click Open.

macOS then keeps the application as an exception, and it opens with a double-click. A Mac that an
employer set to allow App Store apps only will not run Tannin.

The releases will be signed with one self-signed certificate, "Tannin Code Signing", with this SHA-1:

```text
E4A3BD8BEB15FB0AF94C9D413C88A1198D1B0B01
```

To check a download, run `codesign -d -r- /Applications/Tannin.app`. The line it prints ends with
`certificate root = H"e4a3bd8beb15fb0af94c9d413c88a1198d1b0b01"`, the same SHA-1 in lower case.

With Homebrew, the application will install from the tap of the
[homebrew-tap](https://github.com/phorus-group/homebrew-tap) repository:

```bash
brew tap phorus-group/tap
brew trust --tap phorus-group/tap
brew install --cask tannin
```

Homebrew loads a cask from a tap outside its own repositories only after `brew trust`.

### The first start

The setup window opens when no engine is installed. It checks that the Mac runs macOS 27 or
later, offers to install Rosetta when it is missing, downloads and unpacks the engine, and then
offers to install Steam. Installing Steam makes the bottle `Steam`, downloads the Steam installer,
checks it against the SHA-256 of the Steam recipe or, for a file that Valve has replaced, checks
that it has a valid Authenticode signature of Valve Corp., runs it, and starts Steam until its window and sign-in appear. Signing in is done in
the Steam window, with the Steam account.

If you quit setup, it continues from the same step the next time Tannin opens.

When the library opens after setup, a quick tour points at a cover, Add Game, Play and Play with
Friends when a game is installed, the Steam page when Steam is not installed, Bottles, and the menu
bar and Applications switches in Settings, one at a time. Skip Tour ends it, and Help, Tannin Quick
Tour shows it again.

Tannin writes its engines, bottles, downloads and logs to `~/Library/Application Support/Tannin`,
or to the folder that `tannin config home` set.

### Playing a game

The library shows the games of the signed-in Steam account. A game that is not installed has an
Install button, which opens Steam's own install dialog. An installed game has two ways to start:

- Play applies the game's recipe to the bottle the first time, unless the recipe is opt-in, closes
  Steam, and starts the game with `steam.exe -silent -applaunch <app id>`. Steam then starts again
  with the game's settings.
- Play with Friends starts the game with msync and opens the Steam window for the friends list
  and invites. It restarts Steam only when the running Steam has other settings than the game
  needs. How to Play with Friends on the game page lists the steps.

A running game has a Stop button, which ends the processes of the game's folder. The Game menu has
Play, Stop, Show Log and Open Friends List for the game page that is open. The library follows
Steam's installs while Tannin runs, with the download progress on the game's page.

A game also starts from outside the window. Its app in `~/Applications/Tannin` starts it as Play
does, with Tannin in the background. A setting turns these apps off, and a game's page and the
Steam page each have their own switch. With Show Tannin in the menu bar on in Settings, the Tannin
icon in the menu bar lists the games played last and every installed game, and closing the window
keeps Tannin running there. Show Tannin in the Dock off then keeps Tannin out of the Dock while it
has no window open.

## How it works

### The engine

The engine is Wine from the [wine](https://github.com/phorus-group/wine) fork, built for x86_64 with
32-bit support, with DXMT, DXVK, MoltenVK and the `compatdb` library inside. It runs under Rosetta
on Apple silicon. [engine-build/README.md](engine-build/README.md) has its contents and its pins,
and each release will have the exact source of every LGPL part next to the engine.

The fork changes Wine's Mac driver for the Dock and for Steam. The Dock and the app switcher name a
program from the FileDescription of its version resource, or from its file name when that is
empty, as Windows names a taskbar button, and a helper whose name starts with its parent's name,
such as Steam's web helper, shows as the parent. The processes of one program share one Dock tile.
The views a program draws in its child windows are stacked in the Windows order of those windows,
which is what lets the Steam store show inside Steam's window.

The application reads `engine-manifest.json` in its bundle, which names the engine archive and its
SHA-256. A download with another SHA-256 is deleted and refused.

### Two engines

| Engine | What it is | When Tannin uses it |
|---|---|---|
| Intel | The engine above, Wine and the game as Intel code through Rosetta | On an Intel Mac always. On Apple silicon for Automatic, unless the game's file was verified on the Apple silicon engine |
| Apple silicon | Wine built as arm64 code, which translates only the game's own Intel code with FEX. It has the Khronos Vulkan loader with KosmicKrisp and MoltenVK beside it. It runs 64-bit Windows programs only, since 32-bit ones need an entitlement Tannin is not signed with ([engine-build/README.md](engine-build/README.md)) | When Settings or the game's page chooses it, or for Automatic when the game's file was verified on it. Only when the app has `engine-manifest-arm64.json`, the engine runs on this macOS and the game is not 32-bit |

Settings, Engine sets the engine for every game, and a game's page can choose another for that game.
Tannin reads the Windows launch entries of the game in Steam's `appcache/appinfo.vdf` and the PE
header of each of those programs in the game's folder. When every one that is installed is 32-bit,
the game runs on the Intel engine whatever the choice, and Apple silicon is disabled on its page
with an info icon that says why. A game whose programs cannot be read keeps the choice, and the log
says why.
A Steam game starts from the Steam client of its bottle, and a bottle never moves between the two
engines, so a game on the other engine runs in a second Steam bottle, `Steam (Apple silicon)` or
`Steam (Intel)`. Tannin sets it up on the first Play after the player agrees, with the same Steam
recipe and a library list that points at the first bottle's Steam folder, so the game files are
not downloaded again. Steam's installer is 32-bit, so on the Apple silicon engine Tannin copies the
first bottle's Steam client instead, without its games, accounts, settings, logs and caches. The player signs in to Steam there once. Before a game starts in one Steam
bottle, Tannin closes the Steam client of the other.

A game that draws through DXVK on the Apple silicon engine has a Vulkan driver
choice on its page: Automatic, KosmicKrisp or MoltenVK. Automatic is KosmicKrisp on macOS 26 or
later with an Apple GPU and MoltenVK otherwise. Tannin sets `VK_DRIVER_FILES` to the driver's file in
the engine's `share/vulkan/icd.d` and `VK_LOADER_LAYERS_DISABLE=~implicit~`, unless the bottle sets
`VK_DRIVER_FILES` itself. The first line of the game's log names the driver as `vulkan=<driver>`. KosmicKrisp is built from
the `mesa` fork, which adds the non-solid fill mode DXVK requires. MoltenVK lacks five features DXVK
requires, geometry shaders among them, so DXVK on this engine runs on KosmicKrisp. Tannin's DXVK
mode asks compatdb for `dxgi=dxvk` and `d3d9=dxvk`, which put the engine's DXVK first.

### Bottles

A bottle is a Wine prefix, a folder with its own `C:` drive, registry and Windows version, and a
`bottle.json` with its settings. Steam has its own bottle. Other programs go in bottles that the user
makes on the Bottles page, with the Windows version of their choice.

High-resolution mode, on by default for each bottle, gives Windows programs the full pixels of a
Retina display and sets the Windows scale to match the screen, so they draw sharp at their normal
size.

### Graphics

A new bottle starts on the first layer of this list that the engine and the Mac can run:

| Layer | What it does | Runs when |
|---|---|---|
| DXMT | Turns Direct3D 10 and 11 into Metal | The Mac has an Apple silicon GPU |
| DXVK | Turns Direct3D 9, 10 and 11 into Vulkan, which MoltenVK turns into Metal | The engine has DXVK |
| wined3d | Wine's own Direct3D, on OpenGL | Always |

`tannin bottle set <bottle> renderer` also takes `d3dmetal`, Apple's Direct3D 11 and 12 on Metal,
for an engine that has D3DMetal with its licence accepted through `tannin engine accept` or
`tannin engine install --accept-d3dmetal-license`, and `vkd3d`, vkd3d-proton's Direct3D 12 on
Vulkan, for an engine that has it. Tannin's own engine has neither. The Graphics row of a bottle
names a layer set this way, and says Automatic otherwise.

Upscale games with MetalFX in Settings starts each game on DXMT at the logical size of the screen,
half the pixels in each direction on a 2x Retina screen, and DXMT upscales it to the screen's full
resolution with MetalFX spatial scaling while other programs keep the full pixels. It needs an
engine from r20 on, and the game page shows its controls only then. A game that picks the full
resolution itself is presented as before. The setting starts on when the Mac's graphics support
MetalFX. At the first start Tannin upscales a frame from half the main screen's pixel size to its
full size 40 times, takes the median GPU time of the last 30, and keeps the setting on when that is
at most a tenth of one refresh of the screen. Calibrate This Mac in Settings measures it again.
Settings shows the result, and Calibration Details shows every value of the measurement.

Calibrate on a game's page starts the game, waits for steady play under load, and compares the frame
rate with and without MetalFX until two comparisons agree. The game keeps MetalFX when it keeps at
least 97% of its frame rate, and the result applies at once in the running game. Nothing is measured
in a game until the player chooses Calibrate. The game page shows the frame rates and the decision,
with Calibration Details for every run. While the game calibrates, its page shows the current step, and Show
Progress opens a window with each step as it happens: the wait for the first minute and for steady
play, which part of a comparison runs, the comparisons that agree so far and the ones that did not
count with the reason. Time with the game in the background does not count and shows as paused.
Measure Now in that window skips the wait for a game that never loads the graphics enough to start
by itself. After six comparisons that did not count the page says that calibration stopped and
nothing changed, and the next Play tries again. Stop Calibrating keeps no result, and on an engine
from r24 on it also ends the measuring in the running game, which keeps MetalFX on as it started.
Info icons next to these lines explain them when the pointer rests on them. The switch on the game
page sets it by hand. It applies to games started from Tannin, with Play, from the menu bar or from
their apps in Applications.

The game file of a game in `compat-data` names the layer known to work for it, and the game page
shows it. Play starts a game with the layer its game file names when the engine and the macOS
version can run it, and with the bottle's layer when that layer was set by hand or the game file
names none. The `tannin` command line tool sets another layer for one program with `tannin pin
set`, or for one start with `tannin run --renderer`.

### Settings for one game

The settings of a game are its recipe in `compat-data`. `tannin recipe apply` applies a game's
recipe to a bottle, which keeps the recipe's variables for that game, and `tannin run` starts the
game's Steam app id with them. Play applies the game's recipe the first time, unless the recipe is
opt-in, and starts the game with its variables.

The engine also has `compatdb`, a library that Wine's `ntdll` loads in every process before any
Windows code runs. It applies the rules built into it, such as DXMT for every program and fixes for
known programs. Tannin adds `exe=steam:<app id>;dpi_aware=false` in `WINE_COMPATDB` when it starts
a game with MetalFX in a bottle that draws at the logical size of the screen.
[compatdb/README.md](compatdb/README.md) has the rule format.

### Which games run

`compat-data` has one file per game with its renderer, its known issues, its anti-cheat and the
source of each value, and the install recipes of the store clients. The library and the Add Game
window show from it whether a game works, has issues, fails, is not tested, or is not supported.
[compat-data/README.md](compat-data/README.md) has the formats.

`Report a Result` on a game page opens a new issue in this repository, filled in with the game, the
layer Play uses, the engine, the chip, the macOS version and the length of the last session.
Report a Problem in the Help menu, on a game's More menu and in the log sheet opens the bug form,
filled in with the Mac, macOS, the Tannin version and the newest log. Once a day, the workflow `player-reports.yml` opens or
updates a pull request that adds the open reports to `compat-data/reports/`. The next run after the
merge closes those issues. A report that matches no game file gets the `report-no-game` label and a
comment. When the reporter adds a line `game_id: <id>` to the issue, the next run adds the report
and removes the label.

Maintainers update the game files from the reports, and each release includes the game files.

## Not supported

Windows games with kernel-level anti-cheat are not supported, because Vanguard and Easy Anti-Cheat
cannot run on the Mac without a bypass or the vendor's yes.
[docs/conventions/03-anti-cheat.md](docs/conventions/03-anti-cheat.md) has the rule.

## What is in this repository

| Folder | What it is | Licence | Build |
|---|---|---|---|
| [app](app/README.md) | The Mac application, the `tannin` command line tool and the `CompatCheck` package | GPL 3.0 | `swift build -c release` in `app` |
| [engine-build](engine-build/README.md) | The build scripts of the engine and the pins of every component | LGPL 2.1 or later | `make -C engine-build deps package` |
| [compatdb](compatdb/README.md) | The rule library for each process, Mach9's `compatdb` | zlib | `cargo build --release` in `compatdb` |
| [compat-data](compat-data/README.md) | Install recipes, game files, reports and test records, as JSON with a schema | CC0 1.0, and MIT for `anticheat/` | `swift run --package-path app/CompatCheck compat-check compat-data` checks it |
| [tests](tests/README.md) | Scripts that run the store clients and games on Phorus Group's test Macs | GPL 3.0 | |
| [design](design/README.md) | The UI design, with a SwiftUI prototype of every screen | Apache 2.0 | `swift build` in `design/prototype` |
| `docs`, `.github` and the root files | The conventions, the owner steps and the workflows | Apache 2.0 | |

The Wine, DXMT and Mesa forks and the Homebrew tap have their own repositories.
[docs/conventions/01-repositories.md](docs/conventions/01-repositories.md) says which code goes where.

## Licences

Each folder has its own `LICENSE`, because each one has code from projects under a different
licence. The application is a modified version of Highball, which is GPL 3.0. `compatdb` is
Mach9's zlib code, and `compat-data` started from the CC0 data of highball-db.
[NOTICE.md](NOTICE.md) lists every project Tannin is built on, with its licence and where it is
used. `Tannin.app` has the licence texts of its parts in `Contents/Resources/licenses`, and each
engine in `share/licenses`. The About window shows the licence of the application.

## Building and contributing

See [Contributing guidelines](CONTRIBUTING.md).

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team, on the work of the
projects in [NOTICE.md](NOTICE.md).
