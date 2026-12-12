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
  - [Start at login and updates in the background](#start-at-login-and-updates-in-the-background)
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
  free space on the disk of the Tannin folder, which has to be 8 GB or more. Install Rosetta runs
  Apple's `softwareupdate`.
- The engine page downloads the engine that `engine-manifest.json` in the bundle names, with the
  progress, a Pause button, and a message for a network error, a full disk or a damaged download.
  When an engine file has macOS's quarantine attribute, or macOS refuses to start the engine's Wine
  server, the page names the file, with Open Privacy & Security and Check Again.
- The Steam page offers to install Steam, or to skip it. Installing Steam creates the bottle,
  downloads and runs the Steam installer of the Steam recipe in `compat-data`, then starts Steam and
  waits for its window and then for the sign-in. When a step fails, the page names the step and
  offers to try again. Steam's first start fails when Steam does not start, quits without its
  window, or shows no window within 45 minutes.

If you quit setup, it continues from the same step the next time Tannin opens.

### The library

Games lists every game of the signed-in Steam account, and Installed only the installed ones, with
the search field of the toolbar. Each cover shows whether the game works, has issues, fails, is not
tested or is not supported, from its game file in `compat-data`. Games with kernel-level anti-cheat
go to the end of the list, or are hidden with a setting. The programs added from a file follow the
games, as Untested. The first read of the library shows grey covers and Loading library, and the
library is read again whenever Steam changes the app manifest of a game, so an install from a game's
page shows its progress and then Play.

When the app comes with an engine newer than the one in use, the library shows New engine
available with Install Now. After the install each bottle on an older revision of the same engine
moves to the new one once no game of it runs, unless its engine was set with `tannin bottle set
<bottle> engine`. Before a bottle moves, its `AppData`, `Documents`, Steam's `userdata` and
`bottle.json` are copied to `tannin-backups/<date>-before-engine-<engine>/<bottle>` in the Tannin
folder. The move and every launch take the bottle's lock, `.tannin-lock` in its folder, so a launch
from the app or the command line waits for a move and then stops with a message to start it again.
A bottle on an engine macOS blocks, or on a new engine whose check has not run yet, does not start
until the check passes.

### A game's page

| Part | What it does |
|---|---|
| Install | Opens Steam's install window for the game |
| Play | Applies the game's recipe the first time unless the recipe is opt-in, closes Steam, and starts the game with `steam.exe -silent -applaunch <app id>` |
| Stop | Ends the processes whose command line has the game's folder |
| Compatibility | Whether the game runs, from its game file, the date and the chip of its last test when the file has them, and Report a Result, which opens the report form with the game, the layer Play uses, the Mac, the engine and the length of the last session |
| Anti-cheat | The game's anti-cheat, and whether it runs in the kernel |
| Online with friends | Play with Friends starts the game with msync and opens Steam's window, restarting Steam only when the running Steam has other settings than the game needs. Open Friends List opens Steam's friends list. How to Play with Friends opens the five steps of joining and hosting |
| Advanced | On Apple silicon, the engine for this game, Automatic, Apple silicon or Intel, and for a game that draws through DXVK on the Apple silicon engine its Vulkan driver, Automatic, KosmicKrisp or MoltenVK. Each option has an info icon, and Apple silicon and KosmicKrisp a warning icon. For a 32-bit game Apple silicon is disabled and its info icon says the game is 32-bit. `GameProgram` reads the PE header of each Windows program the game's launch entries in Steam's `appinfo.vdf` name, and the game is 32-bit when every installed one is. A game whose programs cannot be read keeps the choice and the log says why. Play of a game whose engine has no Steam bottle yet asks to set one up, and Tannin then installs Steam there and opens it for the sign-in |
| Details | The store, the size on disk, the bottle, the graphics layer of the game file, the engine and, where the game has the choice, the Vulkan driver. For an installed game that starts on DXMT, the Upscale with MetalFX switch with Calibrate and the frame rates calibrated on this Mac, and for an installed game that can run, the Keep in Applications switch |
| More | Show Game Files in Finder, Show Log, Open Bottle, Open Store Page, Report a Problem, Uninstall in Steam |

A game with kernel-level anti-cheat shows why it is not supported in place of the buttons. A game
that did not appear within three minutes of Play, that Steam refused to start, or that quit within
30 seconds or after Wine's crash handler ran shows an error banner with the time it ran, Show Log
and Play Again. Show Log opens the log of that start, taken when Wine opened it, or the newest log of the
Steam bottle when the start ended before Wine ran, or says there is none. Open Store
Page opens the store in the Windows Steam client, or in the browser when Steam is not installed.
The Game menu has Play, Stop, Show Log and Open Friends List for the game page that is open, and
Play is enabled only when the page offers it.

A program added from a file has a page with Play or Stop, Show Log, Open Bottle, Report a Result
and its bottle.

### Steam

The Steam page opens or quits Steam, shows its version and the number of installed games, and has
Repair Steam, which runs the Steam install again in the same bottle and shows its steps on the
page. Its Keep in Applications switch is for Steam's app in Applications. A warning with a Quit
button shows while Steam for Mac is open, because the two clients cannot both connect. Steam shows a
black window when its web helper log says "killing unresponsive browser" since Steam started, or
when a new client has not connected four minutes after its first update. The page then shows an
error banner with Repair Steam.

### Bottles

The Bottles page lists every bottle with its programs and its size. New Bottle makes a bottle with
a name and a Windows version. A bottle's page has:

- Run Program, for an `.exe`, `.msi` or `.bat` file.
- Show in Finder.
- The Windows version, the graphics layer, Automatic unless one was set with `tannin bottle set
  <bottle> renderer`, the engine, the size and the folder of the bottle.
- Use high-resolution mode, on by default, which gives programs the full pixels of the Retina
  display and sets the Windows scale to match the screen, so they draw sharp at their normal size.
- Delete, after a confirmation.

A program that does not start, a bottle that cannot be deleted and a setting that cannot be saved
show an alert with the reason.

### Adding a game or a program

Add Game has two tabs. All Games lists every game of `compat-data` with its status and anti-cheat,
and opens the store page of a game the account does not own. From a File takes a Windows program,
chosen or dropped, and runs it in a new bottle named after the file, with Windows 10, or in a
bottle the user picks. A bottle that cannot be made keeps the sheet open with the reason. A program
goes into the library at once. A `.msi`, or a file with "setup" or "install" in its name, runs as
an installer, and the program it added goes into the library when it ends. When it added more than
one, a sheet asks which. A double click on an `.exe`, or Open With, Tannin on an `.msi` or `.bat`,
opens From a File with that file.

### Settings

| Tab | Setting | What it does |
|---|---|---|
| General | Show unsupported games | Shows or hides the games with kernel-level anti-cheat in the library |
| General | Start Steam when Tannin opens | Opens the Steam window when Tannin starts and Steam is installed and not running. On by default |
| General | Quit Steam when Tannin quits | Closes Steam when Tannin quits. Off by default |
| General | Show a Tannin frame on Windows program icons | Writes the frame as `icon-frame/underlay.png` and `icon-frame/overlay.png` in Tannin's folder and sets `WINE_ICON_UNDERLAY`, `WINE_ICON_OVERLAY` and `WINE_ICON_INSET` for the Windows programs Tannin starts, so the engine draws the frame around their Dock icon. The icons of the apps in Applications get the same frame. On by default |
| General | Keep games and Steam in Applications | Keeps an app in Applications for each installed game and for Steam, unless the game's or Steam's own switch is off. On by default |
| General | Open Tannin at login | Registers Tannin as a login item with `SMAppService.mainApp`. At the first start the item is registered, and the switch removes it and registers it again. On by default |
| General | Show Tannin in the menu bar | Shows the Tannin icon in the menu bar, and keeps Tannin running when its window closes. Off by default |
| General | Show Tannin in the Dock | Off, Tannin has no Dock icon while it has no window open. Only with the menu bar icon on. On by default |
| General | Upscale games with MetalFX | Starts a game on DXMT at the logical size of the screen and upscales it to the window's size with MetalFX, unless the game's own switch or calibration says otherwise. On by default when the Mac's graphics support MetalFX, then set by the measurement of this Mac |
| General | Calibrate This Mac | Measures again how long MetalFX takes to upscale a frame to the main screen's size and sets Upscale games with MetalFX from it |
| Engine | Engine for games | Automatic, Apple silicon or Intel, each with an info icon, and a line with the engine games run on. Automatic is Intel unless a game's file was verified on the Apple silicon engine. Apple silicon is enabled only when the app has an arm64 engine for this Mac. An Intel Mac shows only the line. Automatic by default |
| Engine | Reinstall Engine | Opens the setup window at the checks page |
| Engine | View Source Code | Opens the releases page, where each engine has its source |
| Updates | Check for Tannin updates automatically | Lets Sparkle look for a new Tannin once a day. On by default |
| Updates | Install updates automatically | Sets Sparkle's `SUAutomaticallyUpdate`. Sparkle downloads a new version in the background, and Tannin installs it and opens again when no game runs. Off, Sparkle's update window asks. Only with Check for Tannin updates automatically on. On by default |
| Updates | Update the compatibility list every day | Downloads the `compat-data` archive of the latest release into `compat-data` of the Tannin folder when the last download is a day old, checked every 3 seconds while Tannin runs and when the switch turns on, and an hour after a failed try. The library reads the games from it. On by default |
| Advanced | Write detailed engine logs | Starts Windows programs with `WINEDEBUG=warn+all,fixme+all,+loaddll,+seh` in place of `fixme-all`. Off by default |
| Advanced | Show Logs in Finder | Opens the logs folder |
| Advanced | Run Setup Again | Opens the setup window at its first page |

Check Now shows the time of Sparkle's last check. The application menu has Check for Updates,
through Sparkle. The Help menu has Tannin Quick Tour, Opening Tannin for the first time, which opens
the Installing section of the root README on GitHub, Report a Problem, which opens the bug form
with the Mac, macOS, the Tannin version and the newest log filled in, and Acknowledgements, which
shows `licenses/tannin-NOTICE.md` of the bundle in Finder.

### Keyboard shortcuts

| Keys | What they do |
|---|---|
| Command-N | Add Game |
| Command-O | Run Windows Program |
| Control-Command-S | Show or hide the sidebar |
| Command-1 to Command-4 | Games, Installed, Steam, Bottles |
| Command-Return | Play the game of the open page, when the page offers Play |
| Command-Period | Stop the game of the open page |
| Command-L | Show the log |

### The menu bar icon

With Show Tannin in the menu bar on, the icon's menu has Recently Played, the last three installed
games played by Steam's last played date, Play with every installed game that can run, Open Steam,
Open Tannin, Settings and Quit Tannin. Closing the main window keeps Tannin running. With Show
Tannin in the Dock off, Tannin uses the accessory activation policy while no window is open, so it
has no Dock icon and is not in the app switcher, and the regular policy while a window is open, so
the window has the menu bar and the app switcher.

### Start at login and updates in the background

A start at login, which Tannin reads from the `keyAELaunchedAsLogInItem` flag of the launch event,
opens Tannin in the menu bar only. It has no window and no Dock icon, does not start Steam, and has
the menu bar icon even with Show Tannin in the menu bar off. Open Tannin in the icon's menu, Finder
and Launchpad show the window and the Dock icon. Closing the window then
leaves Tannin in the menu bar, without a Dock icon.

Sparkle checks the feed once a day, also while Tannin only has its menu bar icon. With Install
updates automatically on, it downloads the new version and hands the install to Tannin, which
installs it when no game runs: no game started from Tannin, no game starting, no bottle moving to a
new engine, and no process of a bottle working in a `steamapps/common` folder. While one runs,
Tannin looks again every 10 seconds. When Tannin had no window open, the new version opens in the
menu bar only again. An install chosen in Sparkle's update window waits for the game the same way
before Tannin relaunches. Sparkle checks the EdDSA signature of the download as for every update. A
new engine that comes with the update waits for Install Now in the library, and the bottles then
move to it as in [The library](#the-library).

### Apps in Applications

Tannin keeps one app in `~/Applications/Tannin` for each installed game that can run and one for
Steam, each made by `MacAppStub` with the bundle id `app.tannin.stub.<library id>`. An app opens a
`tannin://` link with the install's token through `open -g`. Tannin plays a Steam game for its link,
opens Steam for `tannin://open/launcher/steam`, and shows the game's page for a link without the
token or for a game that is not installed. A link to a program added from a file, an Epic, GOG or
Battle.net game, or another launcher starts it in its bottle, and without the token shows the
program's page or the window. Tannin writes, renames and removes the apps when it reads the library
and when a switch changes. An app of another program with the same name stays, and Tannin's app
gets " 2" after its name, as does the second of two games whose names give the same file name.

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
| Steam | Steam | The header with Install Steam. Left out when Steam is installed |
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

After the first calibration Settings shows the upscale time and whether Tannin turned MetalFX on,
and Calibration Details opens every value of the measurement and the limit. A calibrated game shows
its two frame rates and what Tannin decided, and its own Calibration Details adds when it ran, the engine, the graphics, the
screen, the sizes and the frame rates of each counted run, which DXMT writes from engine r21 on.

A game follows its own switch when the player set it, then its calibration, then the general switch.
Calibrate asks first, then adds the game to `metalFXCalibrating` and starts it as Play does. While
the game is in that list, Play also sets `DXMT_METALFX_MEASURE_KEEP=0.97` and gives each calibrating
game the `compatdb` rule `exe=steam:<app id>;env=DXMT_METALFX_MEASURE=C:\tannin\metalfx\<app id>`
in `WINE_COMPATDB`. `compatdb` writes the variable into that game's environment only, so DXMT
measures the game in its own folder and Steam's programs not at all. DXMT waits at least 60 seconds and
for 20 seconds in a row with a frame rate within 10% of the second before and at least half the
render passes per frame of the play level. The play level is the fourth busiest second of the last
10, taken once 10 seconds are seen, so a loading screen of up to 3 seconds is left out. Engines
before r27 take the busiest single second. From engine r28 a second in the background or a frame
longer than 2 seconds starts the 20 seconds again. DXMT then counts frames for 5 seconds with
MetalFX, twice without and once more with, keeping the drawable at the same size. A run counts when
both halves of each pair are within 10% and the render passes within 25%. When two runs agree it
turns MetalFX off at once if the rate with it is below 97% of the rate without, and writes the rates
to `<program>.txt` in that folder, or `full` with the size when the game plays at the window's size.
Tannin reads the file when the game stops or its page opens, leaves out Steam's own programs,
deletes it, saves it in `metalFXGameMeasurements` and takes the game out of the list. Setting the
switch by hand or Stop Calibrating also takes it out. Stop Calibrating writes `<program>.stop` next
to each state file of the game, and DXMT from engine r24 on ends the measuring at its next second,
deletes the state file and keeps MetalFX on as it started. Tannin keeps no result for a game that is
not calibrating. The switch is in `metalFXOverrides`.

From engine r22 DXMT also writes `<program>.state` in that folder once a second while it measures:
the phase, whether the game is in the background, the seconds of play waited of 60, the steady
seconds of 20, the part of the comparison of 4 and its second of 6, the comparison number, the
comparisons that did not count of 6, those that agree of 2, and why the last one did not count.
`MetalFXUpscaling.status` reads the newest one that is not Steam's, and marks it paused when the
file is more than 3 seconds old and the calibration has not ended, since a game that stops drawing
writes nothing. From engine r25 the state file also has the frame rate of the last second, the 97%
rule, a `measurement` line for each finished comparison with its four frame rates and render passes
and whether it was kept, and the `decision` line, and DXMT keeps it with `phase done` after the
result. It also appends one line per second to `<program>.samples`: the frame rate, the render
passes, MetalFX on or off, steady or not, counted or not, the comparison and its part.
`MetalFXUpscaling.samples` reads the seconds of the newest session. Under `game.metalFX.calibrating`
the game page shows, once a second, a progress bar of the whole calibration, the time since the game
started and the current comparison, part and frame rate. Show Progress opens
`CalibrationProgressSheet` with the same lines, a checklist of each comparison's parts with what
they measured, and under Show Measurements a chart of every second, the checks of each comparison
and the table of every second. While a calibrating game runs and no state file comes within 15
seconds, or its process runs without `DXMT_METALFX_MEASURE`, the page shows
`game.metalFX.status.notMeasured`. Every Steam the app starts in the Steam bottle while a game is
calibrating gets the measurement variables of every calibrating game, at app start, from the Steam
window, through a Steam link, from Repair and from Play. When Steam runs without them and no game
runs, the app restarts it, and tries again at the next poll when Steam did not stop. Measure Now in the sheet creates `<program>.start` next to the newest state
file through `MetalFXUpscaling.measureNow`, and DXMT starts a comparison at its next second. DXMT
measures only while a window of the game's process is in front, so seconds in the background restart
the current part of a comparison and count toward no wait. While a calibrating game runs, the 3
second process poll collects its result and leaves the state file, so the result shows a few seconds
after DXMT writes it. Engines r22 to r24 delete the state file with the result, and DXMT keeps it
with `phase stopped` after the sixth comparison that did not count. When the session ends that way
without a result, the game goes into `metalFXCalibrationStopped` and the page shows
`game.metalFX.status.stopped` until the next Play, Calibrate, Stop Calibrating or a switch set by
hand. The game stays in `metalFXCalibrating`.

## Using the command line tool

The tool is inside the application at `Tannin.app/Contents/Helpers/tannin`, and `swift build -c
release` builds it as `.build/release/tannin`. It works on the same engines and bottles as the
application. A link from a folder on the `PATH`, such as `/usr/local/bin`, lets a shell call it as
`tannin`, and `tannin play` still finds the application it came with.

```bash
/Applications/Tannin.app/Contents/Helpers/tannin library --installed
ln -s /Applications/Tannin.app/Contents/Helpers/tannin /usr/local/bin/tannin
tannin play steam:620 --wait
tannin engine install <engine manifest .json>
tannin bottle create Games
tannin run Games <path of a Windows program>
```

The engine manifest names the engine archive and its SHA-256, as `engine-manifest.json` in the
bundle does. `bottle create` uses the newest installed engine unless `--engine` names another.

| Command | What it does |
|---|---|
| `config` | Shows the folder of the engines and bottles, moves it with `config home <folder>`, and back with `config home --default` |
| `engine list`, `engine install <manifest>`, `engine accept` | Lists, installs and accepts the licences of engines. `engine install --accept-d3dmetal-license` accepts Apple's licence for D3DMetal in the same step |
| `bottle list`, `create`, `delete`, `set`, `duplicate`, `repair`, `ps`, `kill` | Manages bottles. `set` takes `engine`, which also keeps the bottle off automatic engine moves, `renderer`, `winver`, `sync`, `hud`, `avx`, `dpi`, `retina`, `dxvkasync`, `framegen`, `framegenadaptive`, `framegenflow`, `framegenperformance`, `framegenforcevsync`, `dlloverrides`, `keepfiles` and `env KEY=VALUE` |
| `pin add`, `pin list`, `pin set` | Keeps a program of a bottle with its own arguments, variables and graphics layer |
| `run <bottle> <program>` | Runs a pinned program, a Windows path or a Mac path in a bottle, with `--renderer` for one start, and exits with the program's status |
| `library`, `play <id>` | Lists the library's games, with `--installed` and `--json`, and starts one as the Play button does: a Steam game, an Epic, GOG or Battle.net game, a pinned program, or with `launcher:<id>` a launcher. `play --wait` follows its own request: it returns once the game has quit, fails when the start fails, and fails when it does not start within `--start-timeout` seconds, 600 by default |
| `quit` | Stops every program in Tannin's bottles, Steam too, and quits the application, which `--keep-app` leaves open |
| `recipe apply`, `recipe show` | Applies a recipe to a bottle, or prints it. Recipes are found in the downloaded compatibility list, in the application, and in `compat-data` when the tool runs from `app/` |
| `tricks <bottle> <verbs>` | Runs winetricks verbs in a bottle, without questions, when the engine has winetricks in `tools/` |
| `env <bottle>` | Prints the variables a start in the bottle gets |
| `epic login`, `auth`, `list`, `install`, `launch` | Installs and starts Epic games through Legendary. `install` fails when Legendary refuses it, also for its install lock, and `launch`, with `--offline` for games that allow it, exits with the game's status |
| `gog login`, `auth`, `list`, `install`, `launch` | Installs and starts GOG games through gogdl, with comet for achievements and the cloud saves, which `launch --no-comet` and `--no-saves` turn off. `launch` exits with the game's status |
| `verify` | Starts installed Steam games under one or more graphics layers and records whether each started, crashed, rendered or stayed black, from captures of the game's window, or `noCapture` when no window could be captured |
| `report`, `bugreport` | Opens or prints a pre-filled GitHub issue |

`tannin <command> --help` prints every option.

## Where the files are

Tannin writes its engines, bottles, downloads and logs to `~/Library/Application Support/Tannin`,
or to the folder that `tannin config home` set. The file that names that folder, `config.json`,
stays in `~/Library/Application Support/Tannin`, and the application's settings are in its macOS
defaults.

| In the Tannin folder | What is in it |
|---|---|
| `engines/` | The installed engines |
| `bottles/` | One folder per bottle, with its `C:` drive and `bottle.json` |
| `downloads/` | Downloads |
| `logs/` | The logs, and `sessions.jsonl` with each session of a Steam game of the Steam bottle. At each start Tannin deletes the logs older than 14 days beyond the newest 50, then the oldest until the folder is under 300 MB, and keeps the newest 5 logs and `verify-results.jsonl` in any case |
| `compat-data/` | The compatibility list downloaded every day |
| `tannin-backups/` | The copies made before a bottle moves to a newer engine |
| `running.json` | The games the application runs, for `tannin play --wait` |

The apps for games and stores are in `~/Applications/Tannin`. `tannin bottle set <bottle> keepfiles
off` links a bottle's Documents to the Mac's.

| Variable | What it does |
|---|---|
| `TANNIN_HOME` | Uses another folder in place of `~/Library/Application Support/Tannin`, and `Applications/Tannin` in it in place of `~/Applications/Tannin` |
| `TANNIN_ENGINE_MANIFEST` | Uses another engine manifest in place of the one in the bundle |
| `TANNIN_ENGINE_MANIFEST_ARM64` | Uses another arm64 engine manifest in place of `engine-manifest-arm64.json` in the bundle |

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

`make-app.sh` writes `dist/Tannin.app`, with the `tannin` tool in `Contents/Helpers`. With
`ENGINE_ARCHIVE`, the bundle's engine manifest points at that archive, built with `engine-build`,
and the application checks it by its SHA-256 when it installs it. With `ENGINE_URL` and
`ENGINE_SHA256`, it points at a published engine archive. With neither, it takes the newest archive
in `../engine-build/build/dist`, and a release build without any engine stops.
`ENGINE_ARM64_ARCHIVE`, or `ENGINE_ARM64_URL` with `ENGINE_ARM64_SHA256`, or else the newest archive
in `../engine-build/build/arm64/dist` writes `engine-manifest-arm64.json` for the Apple silicon
engine. Without one the bundle has no arm64 manifest, and Settings offers the Apple silicon engine
disabled. On a GitHub release the `app` job of `default.yml` waits for both engine publish jobs and
sets all four from the archives they uploaded, and `make-app.sh` refuses either manifest when its
SHA-256 is missing or all zeros.
`release` needs the `actool` of full Xcode for the icon, and reads the public key of
the update feed from `SPARKLE_PUBLIC_KEY`. The `app` job of `default.yml` runs both on GitHub's
macOS runner, and makes the disk image with `Scripts/make-dmg.sh`: the application, a link to
Applications, the window background with the three install steps and the window layout of
`Scripts/dmg/DS_Store`. `Scripts/gate.sh` builds the release application, so it needs
`SPARKLE_PUBLIC_KEY` too.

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
