# User flows

Each flow starts with the player's first action and ends where the player has what they came for.
A step names the screen by its id in `screens.md`. A screenshot of each id in light and dark mode
is in `screenshots/`. The words on each screen are in `copy.md`. Steps that macOS or Steam draw
are marked as such, because tannin cannot change them.

The order of the steps matters, so the steps are numbered.

## First install

1. The player downloads `Tannin-<version>.dmg` from the release page and opens it. The disk image
   window, `install.diskImage`, shows the app, an arrow to Applications, and three steps.
2. The player drags tannin to Applications and opens it from there.
3. macOS refuses to open it, because tannin is not notarised. This window is drawn by macOS. The
   player clicks Done.
4. The player opens System Settings, then Privacy & Security, scrolls to Security, and clicks Open
   Anyway next to the line about tannin. The button "is available for about an hour after you try
   to open the app", per `docs/without-apple-program.md`.
5. macOS asks for the login password, then shows the warning again. The player clicks Open.
6. tannin opens with `setup.welcome`. From now on it opens like any other app.

The same four steps are on the release page and in the README as `install.openAnyway`, with the
line for work Macs that allow only App Store apps.

ASSUMPTION: the wording of the macOS window in step 3 on macOS 27 was not seen, because nobody has
opened an unnotarised tannin on this Mac. `docs/without-apple-program.md` says the same.

## First start and engine download

1. `setup.welcome`. The player clicks Start Setup.
2. `setup.checks.ok`. tannin checks the macOS version, Rosetta and free space. An Intel Mac runs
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
- Checksum differs: `setup.engine.checksum`. tannin deletes the file. Download again starts over.
- macOS stops a library of the engine: `setup.engine.blocked`. The player opens Privacy & Security
  with the button, clicks Open Anyway next to the file the page names, comes back, and clicks
  Check again. ASSUMPTION: this happens only when the engine archive carries the quarantine
  attribute. `docs/without-apple-program.md` reports it for Mullion's `winemetal.so`. tannin
  downloads the engine itself, and whether macOS adds quarantine to files a non-sandboxed app
  downloads with URLSession was not checked.

## Steam install and sign-in

1. `setup.steam.offer`. The player clicks Install Steam. Not now goes to `setup.done`, and the
   sidebar later offers Install Steam.
2. `setup.steam.installing`. tannin runs the Steam recipe of `compat-data` and shows its steps.
   Make a bottle for Steam, Install the fonts Steam needs, Download the Steam installer, Run the
   Steam installer, Start Steam the first time. The steps follow `docs/steam.md`.
3. During the first start the page says that Steam downloads about 235 MB in 15 to 25 minutes and
   can look frozen, and shows how long it has run. Cancel stops Steam and goes back to the offer.
4. If Steam quits after its first self-update, tannin starts it again and shows
   `setup.steam.restarted`. `docs/steam.md` names this failure and this fix.
5. Steam shows its own sign-in window, drawn by Steam inside the engine. The tannin window shows
   `setup.steam.signIn`. tannin never sees the password.
   - Steam for Mac is open: `setup.steam.signIn.macSteam`, with Quit Steam for Mac.
     `docs/steam.md` lists "NO CONNECTION right after login" with this cause.
6. The player signs in in the Steam window. tannin sees the signed-in account in Steam's
   `loginusers.vdf` and moves on.
7. `setup.done`. Open the library goes to `library.loading`, then `library.loaded`.

Errors. Any step that fails shows `setup.steam.failed` with the step name, Show Log, Try Again
and Skip Steam. Show Log opens `log.sheet` for the Steam bottle. A Steam installer whose SHA-256
differs from the one in the Steam recipe fails the download step, and the reason is
`setup.engine.check.body`.

## Adding and starting a game

From the Steam library.

1. `library.loaded` lists the games of the signed-in Steam account. Each cover has the name, the
   status from the tannin game list, and whether it is installed. While tannin reads the library
   the page is `library.loading`. If it cannot read it, `library.error`.
2. The player clicks a cover. A game that runs and is not installed opens `game.notInstalled`.
3. The player reads Compatibility and Anti-cheat, then clicks Install in Steam. tannin opens Steam's
   install window for that app id with `steam.exe steam://install/<appid>`. The choice of disk and
   the download are in Steam's window.
4. `game.installing` shows the progress tannin reads from Steam's app manifest, with Show in
   Steam. ASSUMPTION: `steamapps/appmanifest_<appid>.acf` has the bytes downloaded and the total
   while Steam downloads. This was not checked in the Windows client under Wine.
5. When the manifest says installed, the page is `game.ready`. The player clicks Play.
6. `game.starting`. tannin restarts the Steam process with the game settings of the bottle, since
   Steam's window and games need different sync settings (`docs/steam.md`), then runs
   `steam.exe -silent -applaunch <appid>`.
7. `game.running` while the game process lives, with Stop. The game window is in front.
8. When the game quits normally, the page goes back to `game.ready`. tannin restarts Steam with
   its window settings, because the Steam window is empty after a game while the wineserver of the
   game still runs with msync (`docs/steam.md`).

Games the player does not have yet. The player clicks Add Game… in the toolbar. `addGame.list`
searches the tannin game list. Each row shows the status and the anti-cheat line before any
purchase or download, and a Not supported row says the anti-cheat is kernel level and a Mac
cannot load it. A click on a row opens the game page. `addGame.game` is the page of a game not
owned, with the same Compatibility and Anti-cheat cards and Open Store Page in place of Install in
Steam. Open Store Page opens the store page in the Windows Steam client, where the player buys or
installs as usual. A Not supported row opens `game.notSupported.other` or
`game.notSupported.none`, with the reason and Other ways to play, and no Open Store Page.

A Windows program. In `addGame.list` the player switches to From a File, `addGame.program`,
chooses or drops an `.exe` or `.msi`, picks a bottle or New Bottle…, and clicks Add. tannin runs it
in the bottle, and an installed program appears in the library with status Untested.

From an empty library. `library.empty` offers Install Steam, which runs the Steam flow from step
2, and Add Game….

Search. A search in the toolbar with no result shows `library.noResults` with Search All Games.

## A game that cannot run and why

There are three cases, and each shows its reason on the game page before a download.

- Kernel-level anti-cheat. The cover is grey with Not supported. `game.notSupported.other` and
  `game.notSupported.none` say which anti-cheat the game uses, that it needs a driver inside
  Windows that a Mac cannot load, and that tannin does not work around anti-cheat. There is no
  install button. Other ways to play lists the Mac version when Steam has one, and GeForce NOW
  when its game list has the game, as `docs/anti-cheat.md` proposes. Rust shows both, HELLDIVERS 2
  shows none, from the facts in `docs/anti-cheat.md`.
- Tested and failed. `game.fails` shows Broken, the error text of the last test, and the
  test date, Mac and version. Install Anyway is a secondary button.
- Untested. `game.untested` says nobody has tested it, keeps Install in Steam, and offers Report
  a Result.

A Settings switch, Show games that cannot run in tannin, hides the Not supported games. It is on
by default so the player sees the reason before asking a friend about a missing game.

## Joining a friend

Steam has one client process per bottle, and its friends list is part of that process.
`docs/steam.md` says the Steam window "hangs under msync/esync", that games gain frame rate from
msync, and that a game started with `-applaunch` "inherits that client's environment". So a game
with msync needs a Steam process with msync, and that process cannot show a working friends list.
tannin therefore has two ways to start a game.

- Play. tannin quits Steam, restarts the wineserver, starts Steam with the game settings of the
  bottle, msync on, and runs `-applaunch`. Fast, and the friends list is not offered while the
  game runs.
- Play with Friends, and every game that Steam itself starts. Steam keeps its window settings,
  msync and esync off, and the game inherits them. The friends list works, and the game can be
  slower.

ASSUMPTION: Steam's friends list hangs during a game started with Play, the same way the Steam
window hangs under msync. Only a run of the real engine with the Windows Steam client settles it.
The design takes the safe case and does not offer the friends list then.

ASSUMPTION: a game started by Join Game or by an accepted invite runs as a child of the running
Steam process and gets its environment, like `-applaunch`. Not run on the real engine.

Joining a friend who is already playing.

1. On the game page, `game.online`, the player clicks Open Steam friends. If Steam runs with game
   settings and no game runs, tannin restarts it with window settings first. Then tannin runs
   `steam.exe steam://open/friends`, and Steam's friends list opens in its own window.
2. The player right-clicks the friend and chooses Join Game, or accepts the invite. This is
   Steam's own window. Steam starts the game with its window settings.
3. tannin sees the game process start and shows `game.withFriends`, with Stop and Open Steam
   friends.

Hosting or inviting.

1. On `game.online` the player clicks Play with Friends. If Steam runs with game settings, tannin
   restarts it with window settings first. Then it runs `-applaunch`. The page shows
   `game.withFriends`.
2. The player invites friends from the Steam friends list or from the game's own menu.

In both cases.

1. If the player hosts, macOS asks whether the game may accept incoming network connections. The
   player chooses Allow. This window is drawn by macOS.
2. If the game has voice chat, macOS asks for the microphone. The player chooses Allow. The
   engine needs `NSMicrophoneUsageDescription` for this, per `docs/online-play.md`.
3. If the Steam window stops responding, `game.withFriends` says to quit the game. When the game
   ends, tannin restarts Steam with window settings, as `docs/steam.md` does for an empty Steam
   window after a game.

During a game started with Play, `game.running` says the friends list may not respond and points
to Play with Friends. How to Join or Host opens `friends.sheet` with these steps for a player who
asks. The Steam overlay is not offered, because the Steam recipe turns `gameoverlayrenderer` off
for Wine bug 22053 (`docs/steam.md`).

## An update

tannin itself, through Sparkle.

1. Sparkle checks the feed at start and once a day when Check for tannin updates automatically
   is on. Check now in `settings.updates` checks at once.
2. `update.app` shows the new version, the version installed, and the release notes from the
   feed, with Skip this version, Later, and Install and restart.
3. If a game runs, `update.app.wait` says the update installs when the game quits, and Install
   and restart is disabled.
4. Install and restart quits tannin, replaces it, and opens it again on the page it showed.
5. If the EdDSA signature does not match, `update.app.failed` says the update did not install and
   offers Download from the website.

The engine and the game list.

1. tannin checks the release with the app update. A new engine shows `update.engine`, a banner
   on the library with Install now.
2. The engine installs when no game runs. `update.engine.installing` shows the bar in the banner.
3. The game list updates once a day without a question. The date is in `settings.updates`.

ASSUMPTION: the update window is drawn by tannin through Sparkle's custom user driver. Sparkle's
standard window has its own words, and the prototype shows tannin's words.

## An error with its log

1. The game closes with an error. tannin sees the process end with a crash code.
2. The game page shows `game.crashed` with the play time, Show Log and Play Again.
3. Show Log opens `log.sheet`. It shows tannin's lines and the engine lines of that run, with
   Copy Log, Save As…, Report a Problem and Close.
4. Report a Problem opens a new GitHub issue in the browser, with the log and the Mac model filled
   in. The player reads it and chooses whether to send it. tannin sends nothing by itself.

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

- `steam.running`, `steam.off` and `steam.missing` show the state, the Steam version with the date
  tannin last tested it, the bottle and the number of installed games.
- `steam.untestedVersion` warns when Steam updated itself to a version the daily test of
  `docs/implementation-plan.md` has not run yet.
- `steam.broken` shows when the Steam window stays black, with Repair Steam. `steam.repairing`
  runs the steps again and keeps the games and the sign-in.
- `steam.macSteam` shows when Steam for Mac runs at the same time.

## Settings

1. The player chooses tannin, Settings, or presses Command-Comma.
2. The window opens on `settings.general`. The title is the name of the pane.
3. The toolbar switches between General, Engine, Updates and Advanced. Each switch applies at once.
4. Run setup again in `settings.advanced` opens `setup.welcome` and keeps bottles and games.
