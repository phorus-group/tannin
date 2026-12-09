# app

[![GitHub license](https://img.shields.io/badge/license-GPL%203.0-blue.svg?style=flat)](LICENSE)

The Mac application of Tannin, its command line tool `tannin`, and the `TanninKit` library both are
built on. The application installs the engine and the Windows Steam client, shows the Steam library
and starts the games. The bundle id is `app.tannin.Tannin`.

### Table of contents

- [Installing](#installing)
- [Using the application](#using-the-application)
  - [Setup](#setup)
  - [The library](#the-library)
  - [A game's page](#a-games-page)
  - [Steam](#steam)
  - [Bottles](#bottles)
  - [Adding a game or a program](#adding-a-game-or-a-program)
  - [Settings](#settings)
  - [The menu bar icon](#the-menu-bar-icon)
  - [Apps in Applications](#apps-in-applications)
  - [The quick tour](#the-quick-tour)
  - [Upscaling with MetalFX](#upscaling-with-metalfx)
  - [Keyboard shortcuts](#keyboard-shortcuts)
- [Using the command line tool](#using-the-command-line-tool)
- [Where the files are](#where-the-files-are)
- [Building](#building)
- [Code layout](#code-layout)
- [Licence](#licence)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## Installing

The application will not be signed with an Apple Developer ID. The steps to open it the first time
are in the [root README](../README.md#installing).

## Using the application

### Setup

The setup window opens on the first start, and again from Settings with Run Setup Again.

- The checks page shows the macOS version, whether Rosetta is installed on Apple silicon, and the
  free disk space, which has to be 8 GB or more. Install Rosetta runs Apple's `softwareupdate`.
- The engine page downloads the engine that `engine-manifest.json` in the bundle names, with the
  progress, a Pause button, and a message for a network error, a full disk or a damaged download.
- The Steam page offers to install Steam, or to skip it. Installing Steam runs the steps of the
  Steam recipe in `compat-data`, then starts Steam and waits for its window and then for the sign-in.
  When a step fails, the page names the step and offers to try again.

### The library

Games lists every game of the signed-in Steam account, and Installed only the installed ones, with
the search field of the toolbar. Each cover shows whether the game works, has issues, fails, is not
tested or is not supported, from its game file in `compat-data`. Games with kernel-level anti-cheat
go to the end of the list, or are hidden with a setting.

### A game's page

| Part | What it does |
|---|---|
| Install | Opens Steam's install window for the game |
| Play | Starts the game with `steam.exe -silent -applaunch <app id>`, after a Steam restart when the running Steam has other settings than the game needs |
| Stop | Ends the processes whose command line has the game's folder |
| Compatibility | Whether the game runs, from its game file, and a button to report a problem |
| Anti-cheat | The game's anti-cheat, and whether it runs in the kernel |
| Online with friends | Play with Friends starts the game with msync and opens Steam's window. Open Friends List opens Steam's friends list. |
| Details | The store, the size on disk, the bottle and the graphics layer of the game file. For an installed game that starts on DXMT, the Upscale with MetalFX switch with Calibrate and the frame rates calibrated on this Mac, and for an installed game that can run, the Keep in Applications switch |
| More | Show Game Files in Finder, Show Log, Open Bottle, Open Store Page, Report a Problem, Uninstall in Steam |

A game with kernel-level anti-cheat shows why it is not supported in place of the buttons.

### Steam

The Steam page opens or quits Steam, shows the number of installed games, and has Repair Steam,
which runs the Steam install again in the same bottle. Its Keep in Applications switch is for
Steam's app in Applications. A warning with a Quit button shows while Steam for Mac is open, because
the two clients cannot both connect.

### Bottles

The Bottles page lists every bottle with its programs and its size. New Bottle makes a bottle with
a name and a Windows version. A bottle's page has:

- Run Program, for an `.exe`, `.msi` or `.bat` file.
- Show in Finder.
- The Windows version, the engine, the size and the folder of the bottle.
- Use high-resolution mode, on by default, which gives programs the full pixels of the Retina
  display and sets the Windows scale to match the screen, so they draw sharp at their normal size.
- Delete, after a confirmation.

### Adding a game or a program

Add Game has two tabs. All Games lists every game of `compat-data` with its status and anti-cheat,
and opens the Steam store page of a game the account does not own. From a File takes a Windows
program, chosen or dropped, and runs it in a new bottle named after the file, with Windows 10, or in
a bottle the user picks.

### Settings

| Tab | Setting | What it does |
|---|---|---|
| General | Show unsupported games | Shows or hides the games with kernel-level anti-cheat in the library |
| General | Start Steam when Tannin opens | Opens the Steam window when Tannin starts and Steam is installed and not running. On by default |
| General | Quit Steam when Tannin quits | Closes Steam when Tannin quits. Off by default |
| General | Show a Tannin frame on Windows program icons | Sets `TANNIN_ICON_FRAME` for the Windows programs Tannin starts, which draws a Tannin frame around their Dock icon, and draws the same frame on the icons of the apps in Applications. On by default |
| General | Keep games and Steam in Applications | Keeps an app in Applications for each installed game and for Steam, unless the game's or Steam's own switch is off. On by default |
| General | Show Tannin in the menu bar | Shows the Tannin icon in the menu bar, and keeps Tannin running when its window closes. Off by default |
| General | Show Tannin in the Dock | Off, Tannin has no Dock icon while it has no window open. Only with the menu bar icon on. On by default |
| General | Upscale games with MetalFX | Starts a game on DXMT at the logical size of the screen and upscales it to the window's size with MetalFX, unless the game's own switch or calibration says otherwise. On by default when the Mac's graphics support MetalFX, then set by the measurement of this Mac |
| General | Calibrate This Mac | Times one MetalFX upscale to the size of the main screen again and sets Upscale games with MetalFX from it |
| Engine | Reinstall Engine | Opens the setup window at the checks page |
| Engine | View Source Code | Opens the releases page, where each engine has its source |
| Updates | Check for Tannin updates automatically | Lets Sparkle look for a new Tannin once a day. On by default |
| Updates | Update the compatibility list every day | Downloads the `compat-data` archive of the latest release once a day into `compat-data` of the Tannin folder, and the library reads the games from it. On by default |
| Advanced | Write detailed engine logs | Starts Windows programs with `WINEDEBUG=warn+all,fixme+all,+loaddll,+seh` in place of `fixme-all`. Off by default |
| Advanced | Show Logs in Finder | Opens the logs folder |
| Advanced | Run Setup Again | Opens the setup window at its first page |

The application menu has Check for Updates, through Sparkle. The Help menu has Tannin Quick Tour,
opens the steps for the first start, and Report a Problem opens a new GitHub issue with the Mac model and the end of the
log.

### Keyboard shortcuts

| Keys | What they do |
|---|---|
| Command-N | Add Game |
| Command-O | Run Windows Program |
| Control-Command-S | Show or hide the sidebar |
| Command-1 to Command-4 | Games, Installed, Steam, Bottles |
| Command-Return | Play the game of the open page |
| Command-Period | Stop the game of the open page |
| Command-L | Show the log |

### The menu bar icon

With Show Tannin in the menu bar on, the icon's menu has Recently Played, the last three installed
games played by Steam's last played date, Play with every installed game that can run, Open Steam,
Open Tannin, Settings and Quit Tannin. Closing the main window keeps Tannin running. With Show
Tannin in the Dock off, Tannin uses the accessory activation policy while no window is open, so it
has no Dock icon and is not in the app switcher, and the regular policy while a window is open, so
the window has the menu bar and the app switcher.

### Apps in Applications

Tannin keeps one app in `~/Applications/Tannin` for each installed game that can run and one for
Steam, each made by `MacAppStub` with the bundle id `app.tannin.stub.<library id>`. An app opens a
`tannin://` link with the install's token through `open -g`. Tannin plays a Steam game for its link,
opens Steam for `tannin://open/launcher/steam`, and shows the game's page for a link without the
token or for a game that is not installed. Tannin writes, renames and removes the apps when it
reads the library and when a switch changes, and does not change other apps in the folder.

An app's icon is the program's own icon, found by `PEIcon` in the game's folder, or the store
cover cut square, or `steam.exe`'s icon for Steam. With Show a Tannin frame on Windows program icons on, it
is drawn in the frame that the engine draws around a program's Dock icon, and plain with it off.

### The quick tour

The tour starts by itself the first time the main window shows with setup closed, and from Help,
Tannin Quick Tour. Each step shows the page of one part and dims the window around it, with a card
that has the step's title, one sentence, Back, Next and Skip Tour.

| Step | Page | Points at |
|---|---|---|
| Your games | Games | The first cover |
| Add Game | Games | Add Game in the toolbar |
| Play and Play with Friends | The first installed game that can run | Play and Play with Friends. Left out when no installed game can run |
| Steam | Steam | The header with Open Steam |
| Bottles | Bottles | The title and New Bottle |
| Menu bar icon | Settings, General | Show Tannin in the menu bar |
| Games in Applications | Settings, General | Keep games and Steam in Applications |

Right Arrow and Return go on, Left Arrow goes back and Escape skips. Done and Skip Tour set
`tourShown` in the application's defaults, and the tour does not start by itself again. `GuidedTour`
in `TanninKit` has the steps and where the card goes, and `Tour.swift` draws the tour in a borderless
window over the main window or Settings, around the views marked with `tourAnchor`.

### Upscaling with MetalFX

`MetalFXUpscaling` in `TanninKit` decides, the engine's `win32u` gives the game a lower resolution,
and DXMT does the upscaling. A game started with Play or Play with Friends, also from the menu bar
or its app in Applications, gets `DXMT_METALFX_SPATIAL_SWAPCHAIN=auto` when it starts on DXMT and
its switch is on. In a bottle with Retina pixels it also gets `WINE_LOGICAL_MODE=1` and the
`compatdb` rule `exe=steam:<app id>;dpi_aware=false`. The game then runs DPI-unaware, as Windows
runs an old program on a high-DPI screen: it sees the screen, its windows and the current display
mode at 96 DPI, half the pixels in each direction on a 2x screen, and Wine scales its windows to the
full screen. A change to that mode keeps the real one. Steam and other programs stay DPI-aware and
keep the full pixels. With `auto` DXMT upscales the game's back buffer to the window's size in
screen pixels, and presents the back buffer as before when it is already that large. A bottle or
recipe that sets the DXMT variable itself keeps its value. The game page shows the switch only for
an engine whose DXMT can calibrate, found by `MetalFXUpscaling.engineSupports` in the engine's
`d3d11.dll`, so a bottle on an older engine has no MetalFX controls.

The general switch is on when `MTLFXSpatialScalerDescriptor.supportsDevice` is true for the Mac's
GPU, until the Mac is measured. The measurement runs once at the first start and again with
Calibrate This Mac: it upscales a frame from half the main screen's pixel size to its full size 40
times and takes the median GPU time of the last 30. The switch is on when that time is at most a
tenth of one refresh interval of the screen. The values are in `metalFXUpscaling` and
`metalFXMacMeasurement` of the application's defaults.

After the first calibration Settings shows the time and whether MetalFX is on by default, and
Details… opens every value of the measurement and the rule. A calibrated game shows its two frame
rates and what Tannin decided, and its own Details… adds when it ran, the engine, the graphics, the
screen, the sizes and the frame rates of each counted run, which DXMT writes from engine r21 on.

A game follows its own switch when the player set it, then its calibration, then the general
switch. Calibrate asks first, then adds the game to `metalFXCalibrating` and starts it as Play does.
While the game is in that list, Play also sets `DXMT_METALFX_MEASURE=C:\tannin\metalfx\<app id>`
and `DXMT_METALFX_MEASURE_KEEP=0.97`. DXMT waits at least 60 seconds and for 20 seconds in a row of
steady frame rate with at least half the render passes per frame of the busiest second so far. It
then counts frames for 5 seconds with MetalFX, twice without and once more with, keeping the
drawable at the same size. A run counts when both halves of each pair are within 10% and the render
passes within 25%. When two runs agree it turns MetalFX off at once if the rate with it is below
97% of the rate without, and writes the rates to `<program>.txt` in that folder, or `full` with the
size when the game plays at the window's size. Tannin reads the file when the game stops or its
page opens, leaves out Steam's own programs, deletes it, saves it in `metalFXGameMeasurements` and
takes the game out of the list. Setting the switch by hand or Stop Calibrating also takes it out.
The switch is in `metalFXOverrides`.

From engine r22 DXMT also writes `<program>.state` in that folder once a second while it measures:
the phase, whether the game is in the background, the seconds of play waited of 60, the steady seconds of 20, the part of the comparison of 4 and
its second of 6, the comparison number, the comparisons that did not count of 6, those that agree
of 2, and why the last one did not count. `MetalFXUpscaling.status` reads the newest one that is not
Steam's, and marks it paused when the file is more than 3 seconds old, since a game that stops
drawing writes nothing. The game page shows its first line under `game.metalFX.calibrating` once a
second while the game runs, and Show Progress opens `CalibrationProgressSheet` with every line and a
progress bar of the current phase. Measure Now there creates `<program>.start` next to the newest
state file through `MetalFXUpscaling.measureNow`, and DXMT starts a comparison at its next second.
DXMT measures only while a window of the game's process is in front, so seconds in the background
restart the current part of a comparison and count toward no wait. While a calibrating game runs, the 3 second process
poll collects its result and leaves the state file, so the result shows a few seconds after DXMT
writes it. DXMT deletes the state file with the result and keeps it with `phase stopped` after the
sixth comparison that did not count. When the session ends that way without a result, the game goes
into `metalFXCalibrationStopped` and the page shows `game.metalFX.status.stopped` until the next
Play, Calibrate, Stop Calibrating or a switch set by hand. The game stays in `metalFXCalibrating`.

## Using the command line tool

`swift build -c release` builds the tool as `.build/release/tannin`. It works on the same engines
and bottles as the application.

```bash
.build/release/tannin engine install <engine manifest .json>
.build/release/tannin bottle create Games
.build/release/tannin run Games <path of a Windows program>
```

The engine manifest names the engine archive and its SHA-256, as `engine-manifest.json` in the
bundle does. `bottle create` uses the newest installed engine unless `--engine` names another.

| Command | What it does |
|---|---|
| `config` | Shows the folder of the engines and bottles, and moves it with `config home <folder>` |
| `engine list`, `engine install <manifest>`, `engine accept` | Lists, installs and accepts the licences of engines |
| `bottle list`, `create`, `delete`, `set`, `duplicate`, `repair`, `ps`, `kill` | Manages bottles. `set` changes the engine, the graphics layer, the Windows version and the other settings of one bottle |
| `pin add`, `pin list`, `pin set` | Keeps a program of a bottle with its own arguments, variables and graphics layer |
| `run <bottle> <program>` | Runs a pinned program, a Windows path or a Mac path in a bottle, with `--renderer` for one start |
| `library`, `play <id>` | Lists the library's games, and starts one as the Play button does |
| `quit` | Stops every program in Tannin's bottles, Steam too, and quits the application |
| `recipe apply`, `recipe show` | Applies a recipe of `compat-data` to a bottle, or prints it |
| `tricks <bottle> <verbs>` | Runs winetricks verbs in a bottle, without questions, when the engine has winetricks in `tools/` |
| `env <bottle>` | Prints the variables a start in the bottle gets |
| `epic login`, `auth`, `list`, `install`, `launch` | Installs and starts Epic games through Legendary |
| `gog login`, `auth`, `list`, `install`, `launch` | Installs and starts GOG games through gogdl, with comet for achievements |
| `verify` | Starts installed Steam games under one or more graphics layers and records crashes and black screens |
| `report`, `bugreport` | Opens or prints a pre-filled GitHub issue |

`tannin <command> --help` prints every option.

## Where the files are

Everything Tannin writes is in `~/Library/Application Support/Tannin`, or in the folder that
`tannin config home` set.

| Folder | What is in it |
|---|---|
| `engines/` | The installed engines |
| `bottles/` | One folder per bottle, with its `C:` drive and `bottle.json` |
| `downloads/` | Downloads |
| `logs/` | The logs |

The apps for games and stores are in `~/Applications/Tannin`.

| Variable | What it does |
|---|---|
| `TANNIN_HOME` | Uses another folder in place of `~/Library/Application Support/Tannin`, and `Applications/Tannin` in it in place of `~/Applications/Tannin` |
| `TANNIN_ENGINE_MANIFEST` | Uses another engine manifest in place of the one in the bundle |

## Building

```bash
swift build -c release
swift test
```

`swift test` needs the XCTest module of full Xcode.

```bash
ENGINE_ARCHIVE=<engine .tar.xz> Scripts/make-app.sh debug
Scripts/make-app.sh release <version>
```

`make-app.sh` writes `dist/Tannin.app`. With `ENGINE_ARCHIVE`, the bundle's engine manifest points
at that archive, built with `engine-build`, and the application checks it by its SHA-256 when it
installs it. With `ENGINE_URL` and `ENGINE_SHA256`, it points at a published engine archive. On a
GitHub release the `app` job of `default.yml` waits for `engine-build` and sets both from the
release's `SHA256SUMS`, and `make-app.sh` refuses a manifest whose SHA-256 is missing or all zeros.
`release` needs the `actool` of full Xcode for the icon, and reads the public key of
the update feed from `SPARKLE_PUBLIC_KEY`. The `app` job of `default.yml` runs both on GitHub's
macOS runner.

## Code layout

| Path | What is in it |
|---|---|
| `Sources/TanninKit` | Engines, bottles, recipes, the Steam, Epic and GOG libraries, and reports |
| `Sources/TanninApp` | The SwiftUI application, built to `../design/` |
| `Sources/tannin` | The command line tool |
| `CompatCheck/` | The Swift package that reads and checks `compat-data` |
| `Scripts/` | `make-app.sh` and the test scripts |

The conventions are in [docs/conventions/](docs/conventions/):

- [01-structure.md](docs/conventions/01-structure.md)
- [02-swift.md](docs/conventions/02-swift.md)
- [03-recipes-and-data.md](docs/conventions/03-recipes-and-data.md)
- [04-signing-and-updates.md](docs/conventions/04-signing-and-updates.md)
- [05-copied-code.md](docs/conventions/05-copied-code.md)

## Licence

GPL 3.0, because the application is a modified version of Highball.
[NOTICE.md](NOTICE.md) says what was modified and lists the parts of `Tannin.app` that come from
other projects.

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md).

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team, on Highball and the
projects in [NOTICE.md](NOTICE.md).
