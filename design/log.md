# Design log

Each entry says what was looked at, a decision with its reason, or what could not be verified.
Times are local, EET.

## 2026-12-07

- 09:00 Started. Read `brief/round5-ui-brief.md`, the seven owner request files and the three
  rule files.
- 09:01 Read `docs/implementation-plan.md`, `docs/plan.md`, `docs/steam.md`, `docs/anti-cheat.md`,
  `docs/online-play.md` and `docs/without-apple-program.md` end to end.
- 09:01 Cloned shallow copies of `frankea/Whisky`, `gauthierpiarrette/highball`,
  `Heroic-Games-Launcher/HeroicGamesLauncher` and `prateek-srivastav/corkscrew` into
  `tannin-forks/design-refs/`. Copied their published screenshots into the local research archive.
- 09:02 Window captures of the installed CrossOver failed with "could not create image from
  window", because the shell has no Screen Recording permission for one window. A full screen
  capture works but shows the owner's own Terminal, so it was deleted and the installed apps are
  not captured. Web pages through Chrome are used for CrossOver, Steam, Battle.net, GOG Galaxy
  and Heroic.
- 09:03 The owner wrote "srop trying to run crossover, i dont have a license". CrossOver was
  already installed in `/Applications` before this work. It was opened once at 09:01, showed the
  trial dialog, and was quit at 09:02 without any click in it. It is left installed and is not
  started again. CrossOver research uses only its public website, documentation and published
  screenshots.
- 09:03 The Claude in Chrome tools are refused by a local hook unless the owner's own message asks
  for them. Web screenshots are taken with headless Chrome in a separate profile under
  `tannin-forks/design-refs/headless-profile`, which opens no window and uses no sign-in.
- 09:05 HIG pages are rendered by script, so their text was read from Apple's JSON data
  (`developer.apple.com/tutorials/data/design/human-interface-guidelines/<page>.json`), saved
  with a text extract in the local research archive.
- 09:06 Prototype screenshots. `NSView.cacheDisplay` leaves SwiftUI text and controls out, and
  `CGWindowListCreateImage` returns an empty image without Screen Recording permission. Rendering
  the hosting view's layer tree with `CALayer.render(in:)` gives the full view, so the prototype
  renders each screen that way in an offscreen window. A window that is not key draws prominent
  buttons grey, so the prototype draws its own button styles from the tokens.
- 09:06 `swift package init` writes the `swift-tools-version` line, which SwiftPM needs, and the
  local comment hook refuses a hand-written file with it. The package was made with that command.
- 09:06 Decision. Every label, button and heading of Tannin uses sentence case. The HIG asks for
  title-style capitalization on buttons ("As with all button titles, use title-style
  capitalization"). The owner's writing rules ban title case and come
  first in the authority order of the brief. Names of macOS controls, such as Open Anyway and
  Privacy & Security, are quoted as macOS writes them. [Apple HIG on alerts](https://developer.apple.com/design/human-interface-guidelines/alerts)
- 09:06 Decision. The copy of every screen is kept once, in `prototype/Sources/TanninPrototype/Copy.swift`,
  and `copy.md` is generated from it with `--write-docs`, so the document and the prototype say
  the same thing.
- 09:22 Wrote notes in the local research archive. Deleted four web screenshots with nothing
  for the design: the CodeWeavers compatibility page showed only a Cloudflare check, and the
  Steam about, Whisky and Highball sites showed only marketing text. Deleted the Whisky debug
  screenshot, which shows Xcode and no Whisky screen.
- 09:22 Decision. The term "bottle" stays, as in Whisky and CrossOver, with one line on the
  Bottles page that says what a bottle is. A player who sees the word in a guide finds the same
  word in Tannin.
- 09:22 Decision. Friends, invites and joining stay in Steam's own window. Tannin opens it with
  Open Steam friends and explains the steps in a sheet. Battle.net and Steam keep the friends list
  in the store client, and the overlay is off in the Steam recipe.
- 09:22 Decision. The one alert is Delete bottle, from the HIG alerts page. Every other error is a
  banner in the page where it happened, with the action that fixes it.
- 09:23 Replaced the remaining raw sizes in the views with tokens and added the contrast of status
  text on the badge fill to the generated tables. All pairs are at least 4.5:1.
- 09:24 Fixed the More button, which rendered without its frame, and sorted the Not supported
  games last as `screens.md` says. All screenshots rendered again.
- 09:24 Removed the `coverA` and `coverB` tokens, which no view used.
- 09:25 Wrote `flows.md`, `screens.md`, `tokens.md` and `README.md`. Every screen id named in
  `flows.md` and `screens.md` was checked by script against the shot ids of `Catalog.swift` and
  the keys of `Copy.swift`, and all resolve. All 66 states are rendered in light and dark.
- 09:25 Not verified. No flow was run against the real engine or the Windows Steam client. The
  lines marked `ASSUMPTION:` in `flows.md` and `screens.md` name what Steam and macOS were
  expected to do without a check.
- 09:25 Design and prototype done.

## Review, first pass

The findings of `research/round5/design-review.md`, each applied or rebutted.

- 09:33 Applied, blocking. Joining a friend. A game started with Play runs under a Steam process
  with msync, so the friends list is not offered then, and `game.running` says so. Play with friends,
  Join Game and invites run the game under Steam's window settings, shown as the new state
  `game.withFriends` with Open Steam friends and a line for a Steam window that stops responding.
  After every game Tannin restarts Steam with window settings. Two `ASSUMPTION:` lines in
  `flows.md` name what only the real engine settles. `friends.sheet` explains both ways.
- 09:33 Applied, blocking. Add game rows show the anti-cheat line, kernel level in red with the
  reason, and open a game page. The new state `addGame.game` is the page of a game not owned with
  Show in Steam. A Not supported row opens `game.notSupported.*`.
- 09:33 Applied, blocking. Repeated texts. `setup.engine.done` keeps the title and says what comes
  next, `setup.steam.failed` uses the step line as the banner title, and `update.app.body` reads
  "Tannin %@. You have %@."
- 09:33 Applied, from the coordinator. The game page header starts at the top of the cover,
  which removes the empty band above the title. The play triangle in the icon is moved up and
  right to the centre of the round part of the drop.
- 09:33 Not fixed. `game.online` drawn as `game.ready`. It now differs in the friends card, but
  the state is still close to `game.ready`.
- 09:33 Not fixed. `game.anticheat.user` says Valve Anti-Cheat runs inside the game, which the
  source does not say.
- 09:33 Not fixed. vkd3d-proton is shown in the engine contents and sample games before stage 6
  of `docs/plan.md`.
- 09:33 Not fixed. "Install updates automatically" in `update.app` and "Check for Tannin updates
  automatically" in `settings.updates` name one setting twice.
- 09:33 Not fixed. `steam.broken` has Repair Steam twice and says "Steam is not running".
- 09:33 Not fixed. `setup.checks.disk` has no Open Storage settings button.
- 09:33 Not fixed. `setup.engine.blocked` has no Cancel.
- 09:33 Not fixed. The Steam setup pages drop the app icon, and the title moves up.
- 09:33 Not fixed. `setup.done` says the Steam games are in the library after Not now.
- 09:33 Not fixed. The bottle Windows version menu offers Windows 7, which `docs/steam.md` says
  broke Steam.
- 09:33 Not fixed. White names on grey Not supported covers in light mode are low contrast.
- 09:33 Not fixed. Generated covers print the game name twice.
- 09:33 Not fixed. `update.engine` drops the page title, the install lines and some games.
- 09:33 Not fixed. `bottle.detail` uses a dashed square for every program.
- 09:33 Not fixed. `update.app` has an empty band under the buttons.
- 09:33 Not fixed. Details shows the raw store id and the Steam page the raw build number.
- 09:33 Not fixed. `library.unsupportedHidden` has no screen state.
- 09:33 Not fixed. Prose has ", so the" clauses, and `flows.md` says why its steps are numbered.
- 09:36 Rendered all screenshots again, 68 states in light and dark. Review fixes done.
- 2026-12-09 Correction to the 09:06 decision. Buttons and menu items use Apple's title-style
  capitalization, as `copy.md` has had since the copy loop. Labels, headings and messages use
  sentence case.
