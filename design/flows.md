# User flows

Each flow starts with the player's first action and ends where the player has what they came for.
A step names the screen by its id in `screens.md`. A screenshot of each id in light and dark mode
is in `screenshots/`. The words on each screen are in `copy.md`. Steps that macOS or Steam draw
are marked as such, because Tannin cannot change them.

The order of the steps matters, so the steps are numbered.

## First install

1. The player downloads `Tannin-<version>.dmg` from the release page and opens it. The disk image
   window, `install.diskImage`, shows the app, an arrow to Applications, and three steps.
2. The player drags Tannin to Applications and opens it from there.
3. macOS refuses to open it, because Tannin is not notarised. This window is drawn by macOS. The
   player clicks Done.
4. The player opens System Settings, then Privacy & Security, scrolls to Security, and clicks Open
   Anyway next to the line about Tannin. The button "is available for about an hour after you try
   to open the app", per Apple's support page https://support.apple.com/en-us/102445.
5. macOS asks for the login password, then shows the warning again. The player clicks Open.
6. Tannin opens with `setup.welcome`. From now on it opens like any other app.

The same four steps are on the release page and in the README as `install.openAnyway`, with the
line for work Macs that allow only App Store apps.

ASSUMPTION: the wording of the macOS window in step 3 on macOS 27 was not seen, because nobody has
opened an unnotarised Tannin on this Mac.

## First start and engine download

1. `setup.welcome`. The player clicks Start Setup.
2. `setup.checks.ok`. Tannin checks the macOS version, Rosetta and free space. An Intel Mac runs
   the engine without Rosetta, so the page has no Rosetta row there.
   - Rosetta missing: `setup.checks.rosetta`. The player clicks Install Rosetta. macOS shows its
     own Rosetta window, and the player chooses Install there. The row turns to installed and
     Download Engine is enabled.
   - Too little space: `setup.checks.disk`. Download Engine stays disabled until the free space is enough.
     The page checks again when the window comes to the front.
3. The player clicks Download Engine. `setup.engine.downloading` shows a bar, the size done and the time
   left, with Pause and Cancel. Pause leads to `setup.engine.paused` with Resume.
4. The download ends. `setup.engine.verifying` checks the SHA-256 against the release and unpacks.
5. `setup.engine.done`. The player clicks Continue.

Errors during steps 3 and 4.

- Connection lost: `setup.engine.network`, Try Again resumes from the bytes already on disk.
- Disk full: `setup.engine.disk`, Open Storage settings opens System Settings at Storage.
- Checksum differs: `setup.engine.checksum`. Tannin deletes the file. Download again starts over.
- macOS stops a library of the engine: `setup.engine.blocked`. After the install, and again at
  Check Again, Tannin looks for an engine file with the quarantine attribute and starts the
  engine's Wine server once to see whether macOS refuses it. The page names that file. The player
  opens Privacy & Security with the button, clicks Open Anyway next to the file, comes back, and
  clicks Check Again.

## Steam install and sign-in

1. `setup.steam.offer`. The player clicks Install Steam. Not now goes to `setup.done`, and the
   sidebar later offers Install Steam.
2. `setup.steam.installing`. Tannin runs the Steam recipe of `compat-data` and shows its steps.
   Create a bottle for Steam, Download the Steam installer, Run the Steam installer, Update Steam.
   The steps follow the Steam recipe.
3. During the first start the page says that Steam downloads about 235 MB in 15 to 25 minutes and
   can look frozen, and shows how long it has run. Cancel stops Steam and goes back to the offer.
4. If Steam quits after its first self-update, Tannin starts it again and shows
   `setup.steam.restarted`. The known issues of the Steam recipe name this failure and this fix.
5. Steam shows its own sign-in window, drawn by Steam inside the engine. The Tannin window shows
   `setup.steam.signIn`. Tannin never sees the password.
   - Steam for Mac is open: `setup.steam.signIn.macSteam`, with Quit Steam for Mac.
     The known issues of the Steam recipe list "NO CONNECTION right after login" with this cause.
6. The player signs in in the Steam window. Tannin sees the signed-in account in Steam's
   `loginusers.vdf` and moves on.
7. `setup.done`. Open the library goes to `library.loading`, then `library.loaded`.
8. The quick tour starts over the library. [The quick tour](#the-quick-tour)

Errors. Any step that fails shows `setup.steam.failed` with the step name, Show Log, Try Again
and Skip Steam. Show Log opens `log.sheet` for the Steam bottle. A Steam installer whose SHA-256
differs from the one in the Steam recipe fails the download step, and the reason is
`setup.engine.check.body`.

## Adding and starting a game

From the Steam library.

1. `library.loaded` lists the games of the signed-in Steam account. Each cover has the name, the
   status from the Tannin game list, and whether it is installed. While Tannin reads the library
   the page is `library.loading`. If it cannot read it, `library.error`.
2. The player clicks a cover. A game that runs and is not installed opens `game.notInstalled`.
3. The player reads Compatibility and Anti-cheat, then clicks Install in Steam. Tannin opens Steam's
   install window for that app id with `steam.exe steam://install/<appid>`. The choice of disk and
   the download are in Steam's window.
4. `game.installing` shows the progress Tannin reads from Steam's app manifest, with Show in
   Steam. ASSUMPTION: `steamapps/appmanifest_<appid>.acf` has the bytes downloaded and the total
   while Steam downloads. This was not checked in the Windows client under Wine.
5. When the manifest says installed, the page is `game.ready`. The player clicks Play.
6. `game.starting`. Tannin restarts the Steam process with the game settings of the bottle, then runs
   `steam.exe -silent -applaunch <appid>`.
7. `game.running` while the game process lives, with Stop. The game window is in front.
8. When the game quits normally, the page goes back to `game.ready`.

Calibrating a game. The player clicks Calibrate under Upscale with MetalFX in the Details card and
confirms with Play and Calibrate. The game starts at the full resolution of the screen. The player
goes to a busy place and plays. The card shows the resolution, the wait, the measuring and the frame
rate, updated each second. When the game runs smoothly at full resolution, that is the result.
Otherwise the card shows what was measured and the next resolution, with the button
`game.metalFX.next.restart`. The player saves the game and clicks it, Tannin stops the game and
starts it at that resolution, and the player goes back to the same place. Most games need 1 to 3
starts. The result is the highest resolution that runs smoothly, and the next start uses it.
Show Progress opens a sheet with every measured resolution, the running one, and Show Measurements,
closed at first, with the chart and every second DXMT counted. Switching to another app pauses the
measuring. When the wait for steady play does not end, Measure Now in the sheet starts measuring.
A game that quits before it was measured is measured at its next start, at the same resolution.
When the game opens on another screen than the main one, the card says it and goes on with the full
resolution of that screen.
When the game picks a resolution of its own, the card says that automatic calibration isn't possible,
and which resolution to choose once in the game's settings.
[Upscaling with MetalFX](screens.md#upscaling-with-metalfx)

Games the player does not have yet. The player clicks Add Game in the toolbar. `addGame.list`
searches the Tannin game list. Each row shows the status and the anti-cheat line before any
purchase or download, and a Not supported row says the anti-cheat is kernel level and a Mac
cannot load it. A click on a row opens the game page. `addGame.game` is the page of a game not
owned, with the same Compatibility and Anti-cheat cards and Open Store Page in place of Install in
Steam. Open Store Page opens the store page in the Windows Steam client, where the player buys or
installs as usual, or in the browser when Steam is not installed. A Not supported row opens
`game.notSupported.none`, with the reason, and no Open Store Page.

A Windows program. In `addGame.list` the player switches to From a File, `addGame.program`,
chooses or drops an `.exe`, `.msi` or `.bat`, picks a bottle or New Bottle, and clicks Add. A
program goes into the library at once. An installer runs first. Tannin treats a `.msi` file, or a
file with "setup" or "install" in its name, as an installer. When the installer ends with status 0,
the program it added goes into the library. When it added more than one, `addGame.program.pick`
asks which, and when Tannin finds none, it asks for the file. A program in the library has status Untested
and its own page with Play. Opening an `.exe`, `.msi` or `.bat` from Finder with Tannin opens
`addGame.program` with that file.

From an empty library. `library.empty` offers Install Steam, which runs the Steam flow from step
2, and Add Game.

Search. A search in the toolbar with no result shows `library.noResults` with Search All Games.

## A game that cannot run and why

There are three cases, and each shows its reason on the game page before a download.

- Kernel-level anti-cheat. The cover is gray with Not supported. `game.notSupported.body` names
  the anti-cheat. There is no install button.
- Tested and failed. `game.fails` shows Broken, the error text of the last test, and the
  test date, Mac and version. Install Anyway is a secondary button.
- Untested. `game.untested` says nobody has tested it, keeps Install in Steam, and offers Report
  a Result.

A Settings switch, Show games that cannot run in Tannin, hides the Not supported games. It is on
by default so the player sees the reason before asking a friend about a missing game.

## Joining a friend

Steam has one client process per bottle, and its friends list is part of that process.
Wine sets the sync mode when the bottle's wineserver starts. Steam and the game it starts use
that mode. The [Steam recipe](../compat-data/recipes/launchers/steam.json) records the window check.

- Store launchers use the bottle's sync setting unless their recipe lists an override for the
  selected engine. Steam starts games with msync in the default Steam bottle on x64-r9.
- The Steam recipe turns sync off for the standalone window on `x64-sikarugir10.0_6-r0`.
  Games joined from that window can run at a lower frame rate.
- Play starts Steam silently with the bottle's game settings.
- Play with Friends starts the game with msync and opens Steam's window. Tannin restarts Steam
  and the idle wineserver if they need new settings. If another game keeps a different sync mode
  active, the game page shows `steam.open.wait`. The player stops that game and tries again.

Joining a friend who is already playing.

1. On the game page, `game.online`, the player clicks Open Friends List. Tannin runs
   `steam.exe steam://open/friends`.
2. The player right-clicks the friend and chooses Join Game, or accepts the invite. This is
   Steam's own window. The game inherits the launcher client's sync mode.
3. Tannin sees the game process start and offers Stop.

Hosting or inviting.

1. On `game.online` the player clicks Play with Friends. Tannin runs `-applaunch` with msync.
   The page shows `game.withFriends` once the game starts.
2. The player invites friends from the Steam friends list or from the game's own menu.

In both cases.

1. If the player hosts, macOS asks whether the game may accept incoming network connections. The
   player chooses Allow. This window is drawn by macOS.
2. If the game has voice chat, macOS asks for the microphone. The player chooses Allow. The
   app's `Info.plist` carries `NSMicrophoneUsageDescription` for this question.
3. If the Steam window freezes during Play with Friends, `game.online.stuck` says to stop the
   game. When the last game ends, Tannin restores Steam's standalone window settings. The
   window uses the bottle's sync mode unless the recipe lists an override for that engine.

During a game started with Play, `game.running` says the friends list may not respond and points
to Play with Friends. How to Join or Host opens `friends.sheet` with these steps for a player who
asks. The Steam overlay is not offered. The Steam recipe tells the player to turn it off in Steam's
settings when a game misbehaves with it.

## An update

Tannin itself, through Sparkle.

1. Sparkle checks the feed at start and once a day when Check for Tannin updates automatically
   is on. Check now in `settings.updates` checks at once.
2. `update.app` shows the new version, the version installed, and the release notes from the
   feed, with Skip this version, Later, and Install and restart.
3. If a game runs, `update.app.wait` says the update installs when the game quits, and Install
   and restart is disabled.
4. Install and restart quits Tannin, replaces it, and opens it again on the page it showed.
5. If the EdDSA signature does not match, `update.app.failed` says the update did not install and
   offers Download from the website.

The engine and the game list.

1. Tannin checks the release with the app update. A new engine shows `update.engine`, a banner
   on the library with Install now.
2. The engine installs when no game runs. `update.engine.installing` shows the bar in the banner.
3. The game list updates once a day without a question. The date is in `settings.updates`.

ASSUMPTION: the update window is drawn by Tannin through Sparkle's custom user driver. Sparkle's
standard window has its own words, and the prototype shows Tannin's words.

## An error with its log

1. The game closes with an error. Tannin counts a game as crashed when its process ends within 30
   seconds of its start or after Wine's crash handler runs. A launch that Steam refuses, and a game
   that does not appear within three minutes of Play, count as a game that did not start.
2. The game page shows `game.crashed` with the play time, or `game.notStarted.title` for a game
   that did not start, with Show Log and Play Again.
3. Show Log opens `log.sheet`. It shows Tannin's lines and the engine lines of that run, with
   Copy Log, Save Log, Report a Problem and Close.
4. Report a Problem opens the bug form on GitHub in the browser, with the newest log, the Mac
   model, the macOS version and the Tannin version filled in. The player reads it and chooses whether to send it.

The same sheet opens from More, Show Log on every game page, and from Show Log in
`setup.steam.failed`.

## Managing bottles

1. The player clicks Bottles in the sidebar. `bottles.list` explains a bottle in one line and lists
   each one with its program count and size. With none, `bottles.empty`.
2. New bottle opens `bottle.new` with a name and the Windows version, then `bottle.creating`.
3. A click on a bottle opens `bottle.detail` with its programs, Windows version, the graphics line,
   High resolution, engine, size and location, and Show in Finder and Run a program.
4. Delete bottle opens `bottle.deleteConfirm`, the one alert of the app, with the size and that it
   cannot be undone. Cancel is the safe button. Delete bottle removes the folder and goes back to
   `bottles.list`.

The Steam bottle can be deleted like any other. The Steam page then shows `steam.missing`.

## Steam after setup

- `steam.running`, `steam.off` and `steam.missing` show the state, the Steam version, the bottle
  and the number of installed games.
- `steam.broken` shows when the Steam window stays black, with Repair Steam. Repair Steam runs the
  Steam install again in the existing Steam bottle and shows its steps under `steam.repairing`. The
  bottle is not made again, and its games stay in it.
- `steam.macSteam` shows when Steam for Mac runs at the same time.
- Open Steam shows `steam.open.wait` when a running game prevents Steam from switching sync modes.

## Settings

1. The player chooses Tannin, Settings, or presses Command-Comma.
2. The window opens on `settings.general`. The title is the name of the pane.
3. The toolbar switches between General, Graphics, Engine, Updates and Advanced. Each switch applies at once.
4. Run setup again in `settings.advanced` opens `setup.welcome` and keeps bottles and games.
5. Calibrate This Mac under Upscale games with MetalFX draws Tannin's test scene at each resolution for
   3 seconds, shows the step and a progress bar, and sets the resolution for games that aren't
   calibrated. Advanced under it has every value before and after, and the one in use.

## The quick tour

1. The main window shows for the first time with setup closed, and the tour starts after a
   second. Each step shows its page and dims the rest of the window.
2. The player reads the card and clicks Next, or presses Return or Right Arrow. Back or Left Arrow
   goes to the step before.
3. The steps are `tour.library`, `tour.addGame`, `tour.play`, `tour.steam` and `tour.bottles` in the
   main window, then Settings opens on General for `tour.menuBar` and `tour.macApps`.
4. Done on the last step ends the tour. The main window shows Games and Settings stays open.

Skip Tour or Escape ends the tour at any step. After Done or Skip Tour the tour starts again only
from Help, Tannin Quick Tour.

## Playing from the menu bar or Applications

1. The player turns on Show Tannin in the menu bar in `settings.general`. The Tannin icon appears
   in the menu bar. To keep Tannin out of the Dock, the player also turns off Show Tannin in the
   Dock.
2. The player closes the main window. Tannin keeps running in the menu bar.
3. The player clicks the icon and chooses a game under Recently Played or in Play. Tannin starts
   it as the Play button does, and the main window stays closed.
4. Open Tannin in the same menu brings the main window back.

From Applications. With Keep games and Steam in Applications on, the player opens a game from
Spotlight or the Apps view of macOS, or drags its app to the Dock. The app opens Tannin in the
background and Tannin starts the game. A game whose app is not wanted gets its switch turned off
on the game page, and the Steam page has the same switch for Steam.
