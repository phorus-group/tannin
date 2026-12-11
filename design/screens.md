# Screens

Every window, screen and state of Tannin. Each state has an id. The prototype shows the state
under that id, and `screenshots/<id>-light.png` and `screenshots/<id>-dark.png` show it in both
appearances. The words are in `copy.md` under the key named here. Sizes, colours and type are the
tokens of `tokens.md`.

The games, results, dates and sizes in the prototype are sample data. Lantern Rift, Harbor
Kitchen, Tidepool Tactics, Night Courier, Moss and Iron and Quiet Peaks are invented. Rust,
HELLDIVERS 2 and Counter-Strike 2 are shown with the anti-cheat facts of
`docs/conventions/03-anti-cheat.md` and with no test result.

## Information architecture

```
Disk image window
First open guide                    release page and README
Setup window                        first start, and Run setup again
  Welcome, Checks, Engine, Steam offer, Steam install, Steam sign-in, Done
Main window
  Sidebar
    Library   Games, Installed
    Stores    Steam
    Manage    Bottles
  Toolbar     Add Game, Search games
  Pages       Games, Installed, Game page, Program page, Steam, Bottles, Bottle page
  Sheets      Add game, Which program, How joining works, Log, New bottle
  Alert       Delete bottle
Update window
Settings window   General, Engine, Updates, Advanced
Menu bar          Tannin, File, Edit, View, Game, Window, Help
Menu bar icon     Recently Played, Play, Open Steam, Open Tannin, Settings, Quit Tannin
Quick tour        over the main window and the Settings window
Applications      an app for each installed game and for Steam, in ~/Applications/Tannin
```

The sidebar has one level and keeps actions away from the bottom. Tannin keeps the last page and
the window frame between starts. [Apple HIG on sidebars](https://developer.apple.com/design/human-interface-guidelines/sidebars)

Steam is the one store in the app's window. A new store client gets a row under Stores with the
same page shape.

## Window sizes

| Window | Size | Resizable |
|---|---|---|
| Main window | 1100 x 720 at first start, at least 900 x 600 | Yes. Below 1000 pt wide the sidebar hides, as the HIG sidebar page suggests, and View, Show sidebar brings it back |
| Setup window | 640 x 520 | No |
| Settings window | 560 wide, height of the pane | No, minimise and zoom dimmed. [Apple HIG on settings](https://developer.apple.com/design/human-interface-guidelines/settings) |
| Update window | 560 wide | No |
| Sheets | 560 wide, Add game 600, Log 720, New bottle 420 | No |

## Disk image window

`install.diskImage`. The background of the disk image. The app icon on the left, an arrow, the
Applications folder on the right, and a card with `dmg.step1`, `dmg.step2`, `dmg.step3`. The
card is part of the background picture, made from the prototype view. Finder draws the window, so
the picture is the only part Tannin controls, in light appearance only. ASSUMPTION: Finder shows
a disk image background the same in dark mode, which was not checked.

## First open guide

`install.openAnyway`. The same steps as a page of the release notes and of the README section
"Installing". Keys `openAnyway.*`. The steps are numbered
because their order matters. The last line, `openAnyway.managed`, is the warning banner for work
Macs.

## Setup window

One window with one page at a time. The app icon at the top left, the page title in
`TypeStyle.largeTitle`, the content, and the buttons at the bottom. Back and Cancel are on the
left, the forward button on the right. Return presses the forward button, Escape presses Cancel or
Back. Pages slide in from the right with `Motion.standard`, and with Reduce Motion they appear
without movement.

The setup window opens on the first start, and again from Run setup again. Tannin stores the step
reached, so a setup that is quit continues at that step.

| State | Shows | Buttons | Next |
|---|---|---|---|
| `setup.welcome` | `setup.welcome.title`, `.body`, `.time`, `.footnote` | Start Setup | `setup.checks.ok` |
| `setup.checks.ok` | A card with three rows, each a check symbol and a line. macOS version, Rosetta, free space. An Intel Mac has no Rosetta row | Back, Download Engine | `setup.engine.downloading` |
| `setup.checks.rosetta` | The Rosetta row with a cross, Install Rosetta and `setup.checks.rosetta.hint` | Back, Download Engine disabled | macOS Rosetta window, then `setup.checks.ok` |
| `setup.checks.disk` | The space row with a cross and the amounts | Back, Download Engine disabled | `setup.checks.ok` when space is free |
| `setup.engine.downloading` | A progress bar, `setup.engine.progress` with the size and `setup.engine.remaining` with the time left | Cancel, Pause | `setup.engine.verifying` |
| `setup.engine.paused` | The bar stopped | Cancel, Resume | `setup.engine.downloading` |
| `setup.engine.verifying` | Full bar, a small spinner and `setup.engine.verifying`, then `setup.engine.unpacking` | None | `setup.engine.done` |
| `setup.engine.done` | Check symbol and `setup.engine.done` | Continue | `setup.steam.offer` |
| `setup.engine.network` | Error banner `setup.engine.network.*`, the bar in grey at the point it stopped | Cancel, Try Again | Resumes the download |
| `setup.engine.disk` | Error banner `setup.engine.disk.*` with Open Storage Settings | Cancel, Try Again | Restarts the download |
| `setup.engine.checksum` | Error banner `setup.engine.check.*` | Cancel, Download Again | Starts the download over |
| `setup.engine.blocked` | Warning banner `setup.engine.blocked.*` with the file name and Open Privacy & Security | Check Again | `setup.engine.done` when the file opens |
| `setup.steam.offer` | `setup.steam.offer.*` | Not Now, Install Steam | `setup.done` or `setup.steam.installing` |
| `setup.steam.installing` | Four steps, done ones with a green check, the running one in bold with the first start note and the run time, a progress bar | Cancel | `setup.steam.signIn` |
| `setup.steam.restarted` | As above with the info banner `setup.steam.restarted` | Cancel | `setup.steam.signIn` |
| `setup.steam.failed` | The failed step with a red cross and an error banner with `setup.steam.failed.body` and the reason, and Show Log | Skip Steam, Try Again | `log.sheet`, `setup.done`, or the failed step |
| `setup.steam.signIn` | A spinner with `setup.steam.signIn.waiting` | Sign In Later, Show Steam Window | `setup.done` when Steam reports the account |
| `setup.steam.signIn.macSteam` | As above with the warning banner `macSteam.warning` and Quit Steam for Mac | Same | Same |
| `setup.done` | `setup.done.*` | Open Library | `library.loading` |

The engine download bar is determinate, from the HTTP length. Steam's first start bar is
ASSUMPTION: an estimate from the size of the files in Steam's `package` folder against 235 MB.
When Tannin cannot read that size, the bar is an indeterminate bar and the run time stays.

Show the Steam window brings the Steam window to the front and does not skip the sign-in.

## Main window

The sidebar is `Size.sidebarWidth` on `Palette.sidebar`. A row has a symbol, a title, and for
Steam a second line with a dot, green for running and grey otherwise. The selected row has an
`accent` tinted fill and an `accent` symbol. The toolbar has Add Game and the search field on the
right. Command-F puts the cursor in the search field, Command-N opens Add Game.

Banners sit under the toolbar above the page and stay until their cause is gone.

### Library pages

| State | Shows |
|---|---|
| `library.loaded` | Title Games with `library.count`, then a grid of covers. Each cover is `Size.coverWidth` x `Size.coverHeight` with the store art, the name, the status badge and the install line. Games that cannot run have a grey cover and sort last |
| `library.installed` | The same grid with installed games only, title Installed |
| `library.loading` | The title with a small spinner and `library.loading`, and eight grey cover placeholders |
| `library.empty` | Empty state `library.empty.*` with Add a Windows program and Install Steam. Steam's sidebar row says Not installed |
| `library.error` | The last known grid with the error banner `library.error.*` and Open Steam |
| `library.noResults` | Empty state `library.search.none` with Search All Games |

The cover art comes from Steam's library art of the installed client. ASSUMPTION: the Windows
Steam client keeps it in `appcache/librarycache`. When no art exists, Tannin draws the name on a
gradient from the game's id, as the prototype does for every game.

A click or Return on a cover opens the game page. Arrow keys move between covers. The status
badge is a symbol and a word, so it does not depend on colour.

| Status | Symbol | Colour token | Source in the game list |
|---|---|---|---|
| Works | `checkmark.circle.fill` | `statusWorks` | Last test passed every check |
| Playable | `exclamationmark.circle.fill` | `statusIssues` | Last test passed with notes |
| Broken | `xmark.circle.fill` | `statusFails` | Last test failed |
| Untested | `questionmark.circle.fill` | `statusUntested` | No test record |
| Not supported | `nosign` | `statusFails` | Steam label "Uses Kernel Level Anti-Cheat" |

### Game page

A back link to Games, then the cover at `Size.heroCover` with the status badge, the name in
`TypeStyle.largeTitle` and the actions. Under it, Compatibility with the anti-cheat line and
Multiplayer on the left, Details on the right. The Compatibility card of every game page, and the
not supported card, end with Report a Result, `game.compat.report`. It opens the report form with
the game, the layer Play uses, the Mac model, the engine and the length of the last session filled
in.

| State | Actions | Cards |
|---|---|---|
| `game.notInstalled` | Install in Steam, More, and `game.install.hint` | Compatibility, Multiplayer, Details |
| `game.installing` | Progress bar with `game.installing`, Show in Steam | Same |
| `game.ready` | Play, More | Same |
| `game.starting` | Spinner with `game.starting` and `game.starting.detail` | Same |
| `game.running` | Stop, `game.running`, More, and `game.stop.hint` | Multiplayer shows `game.online.solo` and no buttons |
| `game.withFriends` | Stop, `game.running.friends`, More, and `game.stop.hint` | Multiplayer shows `game.online.running`, Open Friends List and `game.online.stuck` |
| `game.crashed` | Play, More, and the error banner `game.crashed.title` with `game.crashed.body` and the play time, or the error banner `game.notStarted.title` for a game that did not start, with Show Log and Play Again above the cards | Same |
| `game.issues` | Install in Steam, More | `game.compat.issues` and one line per known problem |
| `game.untested` | Install in Steam, More | `game.compat.untested` |
| `game.fails` | Install Anyway, More | The error text of the test |
| `game.notSupported.none` | None | `game.notSupported.title` with `.body`, and Other ways to play with `game.notSupported.none` |
| `game.online` | As `game.ready` | The Multiplayer card with Play with Friends, Open Friends List and How to Join or Host |
| `addGame.game` | Open Store Page and `game.store.hint`. The back link says Add Game | Compatibility with the anti-cheat line, and Details with the store only. No Multiplayer card |

On Apple silicon the left column ends with the card `game.engine.title`. It has `game.engine` with
an info icon of `game.engine.info`, then a radio list of `engine.choice.automatic`,
`.appleSilicon` and `.intel`, each followed by an info icon of `engine.info.<choice>`, and Apple
Silicon also by `exclamationmark.triangle` in `statusIssues` with `engine.warning.appleSilicon`.
Apple Silicon is disabled when the app has no arm64 engine for this Mac, and the list is disabled
while the game runs. Under it `game.engine.setup.running` with a small spinner while Tannin sets up
the second Steam bottle, and `game.engine.signIn` after it opened Steam there for the sign-in.
For a game that draws through DXVK or vkd3d-proton on the Apple Silicon engine, a divider and
`game.vulkan` with an info icon of `vulkan.info`, then `game.vulkan.automatic`, KosmicKrisp and
MoltenVK with info icons of `vulkan.info.automatic`, `.kosmicKrisp` and `.moltenVK`, and the
warning icon of `vulkan.warning.kosmicKrisp` after KosmicKrisp. Play of a game on an engine with no
Steam bottle yet opens the alert `game.engine.setup.title` with `.body`, Cancel and
`game.engine.setup.confirm`. The Details card shows `game.details.engine` and, where the game has
the driver choice, `game.details.vulkan`.

The Details card of an installed game that starts on DXMT has the switch `game.metalFX` on a Mac
whose graphics support MetalFX, its label followed by the two MetalFX icons, an info icon of
`metalFX.info` and `exclamationmark.triangle` in `TypeStyle.callout` and `statusIssues` with the
help popover and VoiceOver label `metalFX.warning`, which Settings shows the same way, with the link
Calibrate, `game.metalFX.calibrate`, under it. The switch follows what the player set on it, then
the calibration of the game on this Mac, then the general switch `settings.general.metalFX`. Under
it one line in `TypeStyle.callout`: `game.metalFX.calibrating` with an info icon of
`.calibrating.info`, Show Progress and Stop Calibrating while the game is calibrating, and under it
the state, read once a second. While DXMT writes its state file, a linear progress bar of the whole
calibration, `game.metalFX.status.elapsed` with the time since the game started,
`game.metalFX.status.paused` with an info icon while the game is in the background, and one of
`game.metalFX.line.start`, `.steady`, `.measure` or `.done` with the current measurement, step and
frame rate. While the game runs and no state file is there, `game.metalFX.status.waiting` for the
first 15 seconds and `game.metalFX.status.notMeasured` after that, or at once when the game's
process runs without the measurement variable. Without a running game,
`game.metalFX.progress.notRunning`.

Show Progress opens the sheet `game.metalFX.progress.title`, `Size.sheetWidthLog` wide, with
`.progress.intro`, the same lines and bar, and a checklist. Each measurement,
`game.metalFX.check.measurement`, has the rows `.check.wait` with an info icon, four `.check.step`
rows, steps 1 and 4 `.check.with` and steps 2 and 3 `.check.without`, and `.check.result`; the
decision row `.check.decision` ends the list. A row done has a green check and what was measured:
the seconds played and the steady seconds in a row when the wait ended, also after Measure Now, the
step's average frame rate, `.check.kept.on` or `.kept.off` with both averages, or a red cross with
`.check.discarded.fps` and how far the two frame rates were apart, or `.discarded.scene`, each
followed by `.check.averages` with both averages. The running row has a
small spinner and the second of the step, the frame rate now and the average so far. Pending rows
have an empty circle in `textSecondary`. The list shows two measurements, and adds one each time a
measurement finishes. The decision row shows `game.metalFX.decision.on` or `.off` with
both averages and the 97% limit, `.decision.full`, or `game.metalFX.status.stopped`. Under the
checklist a disclosure group `game.metalFX.data`, closed at first and left as the player last set
it, has the chart `.data.chart` of the frame rate per second, `Size.chartHeight` high, with each
step shaded in `accent` with MetalFX and `textSecondary` without and a line in `textSecondary` with
the step's number where it starts, the checks `.data.check.with`, `.without` and `.passes` of each
finished measurement with their values and limits, and the table `.data.samples` of every second of
the current session, newest first, with the time, frame rate, render passes, MetalFX on or off, the
stage, steady and counted. Measure Now with an info icon is enabled during the waits and adds
`game.metalFX.progress.requested` until the game starts measuring, and Done closes the sheet.
`game.metalFX.status.stopped` replaces the lines, with no bar, after six comparisons that did not
count, and stays after the game quits until the next Play, followed by
`game.metalFX.progress.notRunning` once the game has quit. An info icon is `info.circle` in
`TypeStyle.callout`, its text shows in a help popover and is its VoiceOver label. Otherwise the
line is `game.metalFX.result.on` or `.off` with the two frame rates and what Tannin decided,
`game.metalFX.result` with the frame rates only once the switch was set by hand, each of the
three with an info icon of `.result.info`, or `game.metalFX.full` when the calibration found the
game at the full resolution of the screen.
Details…, `metalFX.details`, next to Calibrate opens a sheet after the measured game, as the
Details… buttons of System Settings do, with the title `metalFX.details.game.title` and labelled
rows: when it was calibrated, the engine, the graphics, the screen with its refresh rate, the render
and output sizes, each counted run with its two parts with and two without MetalFX, the averages,
the rule, the decision and whether the switch was changed by hand. Done closes it. A line whose text
is empty is left out. The switch and Calibrate show only when the bottle's engine can calibrate.
Calibrate opens the alert `game.metalFX.calibrate.title` with `.body`, Cancel and Play and
Calibrate, which starts the game as Play does. Calibrate is disabled while the game runs or is not
fully installed. [Upscaling with MetalFX](#upscaling-with-metalfx)

The Details card of an installed game that can run ends with the switch `game.macApp`. It follows
the general switch `settings.general.macApps` until the player sets it, and then keeps the
player's choice. [Apps in Applications](#apps-in-applications)

More is a menu with `game.menu.*`. Report a Problem opens the issue page in the browser as in
`log.sheet`. Uninstall in Steam opens Steam's uninstall dialog with
`steam.exe steam://uninstall/<appid>`.

Return presses Play when the page shows it. Command-period presses Stop. Play with Friends
starts the game with msync and opens the Steam window. [Joining a friend](flows.md#joining-a-friend)

If a running game prevents Steam from switching sync modes, Play with Friends and Open Friends
List show the warning banner `steam.open.wait` above the cards.

The last test line is `game.compat.lastTest.mac` with the date and chip of the newest test in the
game's `compat-data` file, or `game.compat.lastTest` with the date alone when that test has no chip.
A game without a test date shows no line. The graphics line reads the layer and the Direct3D version from the
per-game file.

### Program page

`program.page`. A program added from a file has a tile after the games in Games and Installed,
with its name drawn on a gradient, the badge Untested and the install line. Its page has the back
link to Games, the cover, the badge, the name, Play or Stop with `game.stop.hint`, and More with
Show Log and Open Bottle. Under it are a Compatibility card with Report a Result and Details with
the bottle. Play runs the program in its bottle with the pin's settings, as `tannin run <bottle>
<program>` does.

### Add game sheet

| State | Shows |
|---|---|
| `addGame.list` | Segmented control All Games and From a File, a search field, `addGame.search.hint`, and a list of rows with a small cover, name, status badge, the anti-cheat line `addGame.row.anticheat.*`, `addGame.row.owned` or Open Store Page, and a chevron. Not supported rows have no Open Store Page. A click or Return on a row opens `addGame.game`, or `game.notSupported.*` for a Not supported game |
| `addGame.program` | `addGame.program.body`, a dashed drop area with Choose File and `addGame.program.drop`, and the bottle menu with New Bottle first. Add stays disabled until a file is chosen. A double click on an `.exe`, `.msi` or `.bat` in Finder opens this tab with the file chosen |
| `addGame.program.pick` | After an installer added more than one program, a sheet with `addGame.program.pick.title`, the new programs as radio buttons, and Skip and Add to Library. When Tannin found none, the sheet has `addGame.program.pick.none` with Choose File and Skip |

Escape closes the sheet.

### How joining works sheet

`friends.sheet`. Five numbered steps `friends.s1` to `friends.s5` and Done. The first three
explain Open Friends List, Play with Friends and the friends list window, from the flow
"Joining a friend" in `flows.md`.

### Steam page

A header with the Steam symbol, the title, the state line and the buttons on the right, then
cards for the version and for Repair Steam.

| State | Header buttons | Content |
|---|---|---|
| `steam.running` | Quit Steam, Open Steam | Version, bottle, games installed, the Repair card |
| `steam.off` | Open Steam | Same |
| `steam.missing` | Install Steam | |
| `steam.broken` | Open Steam | Error banner `steam.broken.title` with Repair Steam |
| `steam.repairing` | None | A card with the repair steps and a bar, Repair disabled |
| `steam.macSteam` | Quit Steam, Open Steam | Warning banner `macSteam.warning` with Quit Steam for Mac |

The version card ends with the switch `steam.macApp` for Steam's app in Applications. It follows
the general switch the same way as a game's.

Open Steam shows the warning banner `steam.open.wait` below the header if a running game prevents
the sync mode from changing.

Tannin shows the black window error when the Steam web helper log has the line "killing
unresponsive browser" since Steam started, or when the Steam logs show the client has not connected
four minutes after its first update. Repair Steam is always on the page, for the cases Tannin does not
detect.

### Bottles

| State | Shows |
|---|---|
| `bottles.list` | Title with New bottle, `bottles.intro`, and a list of rows with the bottle symbol, name and `bottles.row` |
| `bottles.empty` | `bottles.intro` and the empty state `bottles.empty.*` |
| `bottle.detail` | Back link, name, Show in Finder and Run a program, a Programs card, a Settings card with Windows version, Graphics, High resolution, engine, size and location, and Delete bottle at the bottom right |
| `bottle.new` | Sheet with Name and Windows version, Cancel and Create |
| `bottle.creating` | The same sheet with a spinner and `bottle.new.creating`, Create disabled |
| `bottle.new.failed` | The same sheet with the error banner `bottle.new.failed` and the reason, Create enabled again. Add in the Add game sheet shows the same banner when its new bottle fails |
| `bottle.deleteConfirm` | Alert with the app icon, `bottle.delete.title` and `.body`, Delete bottle in the red text style and Cancel. Neither button is the default, so Return does nothing. The HIG alerts page advises this for an alert people should read |

Run a program opens a file panel for `.exe`, `.msi` and `.bat`. When a program does not start or
ends with a nonzero exit code, a bottle delete fails or a setting is not saved, Tannin shows an
alert with `bottle.run.failed`, `bottle.delete.failed` or `bottle.save.failed`, the reason or
`bottle.run.exitCode`, and OK. The Windows version menu lists
Windows 10, Windows 11 and Windows 7.

### Log sheet

`log.sheet`. Title `log.title` with the game name, the log in `TypeStyle.mono` with text
selection, `log.report.hint`, and Copy log, Save as file, Report a problem and Close. The log is
Tannin's lines and the engine output of the last run of that game or bottle, newest at the bottom,
scrolled to the end when the sheet opens.

## Update window

| State | Shows |
|---|---|
| `update.app` | App icon, `update.app.title`, `update.app.body`, What is new with the release notes, Install updates automatically, and Skip this version, Later, Install and restart |
| `update.app.wait` | The same with the info banner `update.app.wait`, Install and restart disabled |
| `update.app.failed` | `update.failed.*` with Close and Download from the website |
| `update.engine` | Info banner on the library, `update.engine.banner` with Install now |
| `update.engine.installing` | The banner with `update.engine.installing` and a bar |

## Settings window

Toolbar panes with a symbol and a word. The window title is the pane name.

| State | Content |
|---|---|
| `settings.general` | Show games that cannot run in Tannin, on. Start Steam when Tannin opens, on. Quit Steam when Tannin quits, off. Show a Tannin frame on Windows program icons, on. Keep games and Steam in Applications, on. Show Tannin in the menu bar, off. Show Tannin in the Dock, on, and disabled while the menu bar icon is off. A separate group with Upscale games with MetalFX, its two MetalFX icons and its hint, on when the graphics support MetalFX and disabled when they don't, and a line with `settings.general.metalFX.result.on` or `.off` after the first calibration, `.measuring` with a small spinner while this Mac is measured, or `.unsupported`, with Details… and Calibrate This Mac on the right. Details… opens the sheet `metalFX.details.mac.title` with when it ran, the graphics, the screen, the render and output sizes, the upscale time, the rule with its limit in milliseconds, the decision and whether the switch was changed by hand. Empty texts are left out |
| `settings.engine` | `settings.engine.choice` with the options of the game page in one row, then `settings.engine.using` with the engine games without their own choice run on, followed by `settings.engine.unavailable` when the Apple Silicon option is disabled. An Intel Mac shows only `settings.engine.intelOnly`. Then the installed engine with its version and contents, Download the engine again, Source code of this engine |
| `settings.updates` | Check for Tannin updates automatically, on. Update the game list every day, on. Check now with the last check time. The date of the game list |
| `settings.advanced` | Write detailed engine logs with its hint, off. Show logs in Finder. Run setup again |

Source code of this engine opens the release page, where the LGPL source pack of the engine is.

## Menu bar

| Menu | Items |
|---|---|
| Tannin | About Tannin, whose window shows the licence, the credits and the copyright, Check for Updates…, Settings… with Command-Comma, Hide Tannin, Quit Tannin with Command-Q |
| File | Add Game with Command-N, Run Windows Program… with Command-O, Close Window with Command-W |
| Edit | The standard items |
| View | Show Sidebar with Control-Command-S, Games with Command-1, Installed with Command-2, Steam with Command-3, Bottles with Command-4 |
| Game | Play with Command-Return, Stop with Command-period, Show Log with Command-L, Open Friends List |
| Window | The standard items |
| Help | Tannin Quick Tour, Opening Tannin for the First Time, Report a Problem, Acknowledgements, which shows the licences folder of the app in Finder with the notice of every project Tannin is built on selected |

The menu items use Apple's title-style capitalization, like the buttons in `copy.md`. Game menu items are disabled when no
game page is open.

## Menu bar icon

Shown while `settings.general.menuBar` is on, which is off at first, because the HIG leaves that
choice to the player. [Apple HIG on the menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar)
The icon is the drop of the app icon with the play triangle cut out, drawn as a template image so
macOS colours it for a light or dark menu bar. VoiceOver reads `ax.menuBar`. A click opens a menu.

| Item | Shows | Action |
|---|---|---|
| `menuBar.recent` | A section header and up to three installed games that can run, newest play first, by Steam's last played date. Hidden when no game was played | Plays the game, as Play on its page |
| `menuBar.play` | A submenu of every installed game that can run, by name. Disabled when there is none | Plays the game |
| `menuBar.openSteam` | Shown when Steam is installed | As Open Steam on the Steam page |
| `menuBar.open` | | Opens the main window and brings Tannin to the front |
| `menuBar.settings` | Command-Comma | Opens Settings in front |
| `menuBar.quit` | Command-Q | Quits Tannin. Steam and the games keep running unless Quit Steam when Tannin quits is on |

With the menu bar icon on, closing the main window keeps Tannin running. With
`settings.general.dock` off as well, Tannin has no Dock icon while it shows no window, and gets
its Dock icon, its menus and its place in the app switcher back while a window is open.

## Quick tour

The tour shows the main parts of Tannin one at a time. It comes after launch, is short and can be
skipped, as the HIG onboarding page asks. [Apple HIG on onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)
It runs by itself once, the first time the main window shows while setup is closed, and again
from Help, Tannin Quick Tour, the name Photos gives its own tour in its Help menu. Done on the last
step and Skip Tour both mark it as seen, so it never starts by itself again.

A step dims the window and leaves a rounded hole around the control it names. Beside the hole a
card of `Size.tourCard` on `surfaceRaised` with an arrow toward the hole shows `tour.progress`,
the step title and one sentence, Skip Tour on the left, and Back and Next on the right. Next reads
Done on the last step, and the last step has no Skip Tour. The card sits below the control, or
above, or beside it, whichever fits in the window, and for two controls next to the upper one. A click on the dimmed part does nothing.
Right Arrow and Return go to the next step, Left Arrow goes back, Escape skips the tour.

| Step | Shows | Points at |
|---|---|---|
| `tour.library` | Games | The first cover, or the empty state |
| `tour.addGame` | Games | Add Game in the toolbar |
| `tour.play` | The page of the first installed game that can run, by name | Play and Play with Friends. Left out when no installed game can run |
| `tour.steam` | Steam | The header with Open Steam, with `tour.steam.missing` when Steam is not installed |
| `tour.bottles` | Bottles | The title, New Bottle and `bottles.intro` |
| `tour.menuBar` | Settings, General | The switch `settings.general.menuBar` |
| `tour.macApps` | Settings, General | The switch `settings.general.macApps` |

Tannin opens Settings for the last two steps, and Back from `tour.menuBar` closes it again. When
the tour ends the main window shows Games, and Settings stays open. With Reduce Motion the hole
moves between steps without animation.

## Apps in Applications

Tannin keeps a small app in `~/Applications/Tannin` for each installed game that can run, and one
for Steam while Steam is installed, so they show in the Apps view of macOS, in Spotlight and in
Finder. An app opens a play link in Tannin, which starts the game in the background as Play does,
or opens Steam. An app follows the switches of `settings.general.macApps`, `game.macApp` and
`steam.macApp`. Tannin adds, renames and removes the apps when the library or a switch changes.

The icon is the program's own icon, or the store cover cut square when the program has none. With
`settings.general.iconFrame` on, the icon sits in the same Tannin frame the engine draws around the
program's Dock icon, and with it off the icon is plain, as in the Dock. Tannin draws the icons again
when that switch changes.

## Upscaling with MetalFX

With upscaling on for a game, the game starts at the logical size of the screen, half the pixels in
each direction on a 2x Retina screen, while other programs keep the full pixels. DXMT upscales the game to
the window's full size with MetalFX spatial scaling, and a game that renders at the full size is
presented as before. Only Direct3D 10 and 11 games on DXMT are upscaled. Games that ship DLSS use
the bottle's DLSS switch, which reaches MetalFX's temporal scaler through the game.

The general switch starts on when the Mac's graphics support MetalFX. At the first start Tannin
measures how long MetalFX takes to upscale one frame to the size of the main screen, and keeps the
switch on when that is at most a tenth of one refresh of the screen. Calibrate This Mac in Settings
measures again. This draws nothing on the screen.

A game is calibrated only after the player chooses Calibrate on its page and confirms. DXMT then
waits for steady play under load, leaving out menus and loading screens, and compares the frame
rate with and without MetalFX in 24 second runs. The game's own image and resolution do not change,
only the last scaling step, and the picture is a little softer for half of each run. Two runs that
agree end the calibration. The game keeps MetalFX when it keeps at least 97% of its frame rate with
it, and the result applies at once in the same session and in later ones. A session that ends
before that tries again at the next Play. A game that played at the full resolution of the screen
shows `game.metalFX.full`. The game page follows the calibration live, step by step, so the player
can see that it runs and why a comparison did not count. Calibrate This Mac takes well under a second
and keeps its spinner.

## Accessibility

- Every control has a VoiceOver label from `copy.md`. A cover reads `ax.cover`, the name, status
  and install line in one element. A status badge reads `ax.badge` with `status.<name>.help`. A
  step of setup reads `ax.stepDone`, `ax.stepNow`, `ax.stepNext` or `ax.stepFailed`. A known problem
  reads `ax.issue`. Progress reads `ax.progress`. The app icon reads `ax.appIcon`.
- Every status or warning symbol shows what it means in a help popover, and VoiceOver reads the
  same text: the status badge `status.<name>.help`, the known problem symbol
  `game.compat.issue.help`, the banner symbols `banner.info`, `.warning` and `.error`, the step
  symbols `step.done`, `.now`, `.next` and `.failed`, and the setup checks `setup.checks.ok` and
  `.missing`. An info icon, `info.circle`, shows a short explanation the same way. A help popover
  opens after the pointer rests on the symbol for 400 ms and closes when it leaves, also while
  Tannin is in the background, where macOS shows no help tags. A click opens it until the next
  click elsewhere. A badge inside a cover, a program tile or a row of Add Game opens it on hover
  only, because a click there opens the game. The text is `TypeStyle.callout`, at most
  `Size.helpWidth` wide.
- Page titles and card titles carry the header trait, so the VoiceOver rotor jumps between them.
- Status never depends on colour alone. Each badge has a symbol and a word, and grey covers also
  say Not supported.
- Every action has a keyboard path. Tab moves through the controls of a page, arrows move in the
  grid and the sidebar, Return and Escape act as in the setup window and sheets.
- Text uses the system text styles, so it grows with the system text size.
- With Reduce Motion, pages and banners appear without movement, and `Motion.animation` returns
  no animation.
- With Increase Contrast, card borders use `textSecondary` in place of `separator`. Missing info:
  separate increased contrast colour values for the status tokens were not made.
- The contrast of every text and background pair is in `tokens.md`.
