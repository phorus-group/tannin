# Copy

Every label, message and button of tannin, by screen. This file is written by the prototype
(`swift run TanninPrototype --write-docs ..`) from `prototype/Sources/TanninPrototype/Copy.swift`,
so the prototype shows the same text. `%@` is a value put in at run time, `%d` a number.


## Disk image window

| Key | Text |
|---|---|
| `dmg.step1` | Drag tannin to Applications. |
| `dmg.step2` | Open tannin from Applications. macOS stops it the first time. |
| `dmg.step3` | Open System Settings, then Privacy & Security, and click Open Anyway. You do this once. |

## First open guide

| Key | Text |
|---|---|
| `openAnyway.title` | Opening tannin the first time |
| `openAnyway.why` | tannin is made without a paid Apple developer account, so Apple has not checked it. macOS asks you to allow it once. |
| `openAnyway.s1` | Open tannin from Applications. macOS says it cannot open it. Click Done. |
| `openAnyway.s2` | Open System Settings and choose Privacy & Security. |
| `openAnyway.s3` | Scroll to Security. Next to the line about tannin, click Open Anyway. The button is there for about an hour after step 1. |
| `openAnyway.s4` | Enter your Mac login password, then click Open. |
| `openAnyway.after` | After this, tannin opens like any other app. |
| `openAnyway.managed` | On a work Mac that allows only App Store apps, the Open Anyway button can be missing. tannin cannot run on such a Mac. |

## Setup window

| Key | Text |
|---|---|
| `setup.window.title` | Set up tannin |

## Setup, welcome

| Key | Text |
|---|---|
| `setup.welcome.title` | Welcome to tannin |
| `setup.welcome.body` | tannin runs Windows games on this Mac, so you can play with friends who use Windows PCs. Setup downloads the Windows engine and installs Steam for you. |
| `setup.welcome.time` | Setup takes about 30 minutes. Most of it is Steam's first start. |
| `setup.welcome.start` | Start setup |
| `setup.welcome.footnote` | tannin is free and open source. Games with kernel-level anti-cheat do not run in it. |

## Setup, checks

| Key | Text |
|---|---|
| `setup.checks.title` | Checking this Mac |
| `setup.checks.macos.ok` | macOS %@ |
| `setup.checks.rosetta.ok` | Rosetta is installed |
| `setup.checks.rosetta.missing` | Rosetta is not installed. The engine needs it to run Windows programs. |
| `setup.checks.rosetta.button` | Install Rosetta |
| `setup.checks.rosetta.hint` | macOS opens a window about Rosetta. Choose Install there. |
| `setup.checks.disk.ok` | %@ free. Setup needs about %@. |
| `setup.checks.disk.low` | Only %@ free. Setup needs about %@. |
| `setup.checks.continue` | Continue |

## Setup, every page

| Key | Text |
|---|---|
| `setup.back` | Back |

## Setup, engine

| Key | Text |
|---|---|
| `setup.engine.title` | Downloading the engine |
| `setup.engine.body` | The engine is the part that runs Windows programs. It is downloaded once, and tannin updates it. |
| `setup.engine.progress` | %@ of %@, about %@ left |
| `setup.engine.verifying` | Checking the download |
| `setup.engine.unpacking` | Unpacking the engine |
| `setup.engine.pause` | Pause |
| `setup.engine.resume` | Resume |
| `setup.engine.cancel` | Cancel |
| `setup.engine.done` | The engine is ready |
| `setup.engine.done.next` | Next, tannin can install Steam for you. |

## Setup, engine error

| Key | Text |
|---|---|
| `setup.engine.network.title` | The download stopped |
| `setup.engine.network.body` | This Mac lost the connection to the download server. tannin keeps the part that was already downloaded. |
| `setup.engine.retry` | Try again |
| `setup.engine.disk.title` | Not enough free space |
| `setup.engine.disk.body` | The engine needs %@ and this Mac has %@ free. Empty the Trash or remove files, then try again. |
| `setup.engine.disk.button` | Open Storage settings |
| `setup.engine.check.title` | The download is damaged |
| `setup.engine.check.body` | Its checksum is different from the published one, so tannin deleted it. |
| `setup.engine.check.button` | Download again |
| `setup.engine.blocked.title` | macOS stopped a part of the engine |
| `setup.engine.blocked.body` | macOS did not open %@. Open System Settings, go to Privacy & Security, and click Open Anyway next to its name. Then come back here. |
| `setup.engine.blocked.button` | Open Privacy & Security |
| `setup.engine.blocked.retry` | Check again |

## Setup, Steam

| Key | Text |
|---|---|
| `setup.steam.offer.title` | Install Steam? |
| `setup.steam.offer.body` | tannin installs the Windows version of Steam, with the settings that make it work on a Mac. Your Steam games and friends list come with it. |
| `setup.steam.offer.install` | Install Steam |
| `setup.steam.offer.skip` | Not now |
| `setup.steam.offer.note` | You can install Steam later from the sidebar. |
| `setup.steam.installing.title` | Installing Steam |
| `setup.steam.step.bottle` | Make a bottle for Steam |
| `setup.steam.step.fonts` | Install the fonts Steam needs |
| `setup.steam.step.download` | Download the Steam installer |
| `setup.steam.step.install` | Run the Steam installer |
| `setup.steam.step.firstStart` | Start Steam the first time |
| `setup.steam.firstStart.note` | On its first start Steam downloads about 235 MB of updates. This takes 15 to 25 minutes, and the Steam window can look frozen. Leave it open. |
| `setup.steam.elapsed` | Running for %@. |
| `setup.steam.restarted` | Steam closed after its update. tannin started it again. |

## Setup, Steam sign-in

| Key | Text |
|---|---|
| `setup.steam.signIn.title` | Sign in to Steam |
| `setup.steam.signIn.body` | Steam is open in its own window. Sign in there with your Steam account. tannin never sees your password. |
| `setup.steam.signIn.waiting` | Waiting for you to sign in |
| `setup.steam.signIn.show` | Show the Steam window |
| `setup.steam.signIn.later` | Sign in later |

## Setup, Steam sign-in, and Steam page

| Key | Text |
|---|---|
| `macSteam.warning` | The Mac version of Steam is open. Quit it, because Steam loses its connection when both versions use one account. |
| `macSteam.quit` | Quit the Mac Steam app |

## Setup, Steam error

| Key | Text |
|---|---|
| `setup.steam.failed.title` | Steam did not install |
| `setup.steam.failed.body` | The step "%@" stopped with an error. The log shows what happened. |
| `setup.steam.failed.retry` | Try again |
| `setup.steam.failed.skip` | Skip Steam for now |

## Setup, done

| Key | Text |
|---|---|
| `setup.done.title` | tannin is ready |
| `setup.done.body` | Your Steam games are in the library. Each game shows whether it runs before you download it. |
| `setup.done.open` | Open the library |

## Sidebar

| Key | Text |
|---|---|
| `sidebar.section.library` | Library |
| `sidebar.section.stores` | Stores |
| `sidebar.section.manage` | Manage |
| `sidebar.games` | Games |
| `sidebar.installed` | Installed |
| `sidebar.steam` | Steam |
| `sidebar.steam.running` | Running |
| `sidebar.steam.off` | Not running |
| `sidebar.steam.missing` | Not installed |
| `sidebar.bottles` | Bottles |

## Toolbar

| Key | Text |
|---|---|
| `toolbar.addGame` | Add game |
| `toolbar.search` | Search games |
| `toolbar.activity` | Show activity |

## Games

| Key | Text |
|---|---|
| `library.title` | Games |
| `library.installed.title` | Installed |
| `library.count` | %d games |

## Games, empty

| Key | Text |
|---|---|
| `library.empty.title` | No games yet |
| `library.empty.body` | Install Steam to see your Steam games here, or add a Windows program you already have. |
| `library.empty.installSteam` | Install Steam |
| `library.empty.addProgram` | Add a Windows program |

## Games, loading

| Key | Text |
|---|---|
| `library.loading` | Reading your Steam library |

## Games, error

| Key | Text |
|---|---|
| `library.error.title` | tannin cannot read your Steam library |
| `library.error.body` | Steam is not signed in, or it is still updating. Open Steam and sign in, and tannin reads the library again. |
| `library.error.openSteam` | Open Steam |

## Games, search

| Key | Text |
|---|---|
| `library.search.none` | No game called "%@" in your library |
| `library.search.hint` | Add game finds games from the tannin game list that you do not have yet. |
| `library.search.add` | Search in Add game |

## Games

| Key | Text |
|---|---|
| `library.unsupportedHidden` | %d games that cannot run in tannin are hidden. Show them in Settings. |

## Status badge

| Key | Text |
|---|---|
| `status.works` | Runs |
| `status.issues` | Runs with problems |
| `status.fails` | Does not run |
| `status.untested` | Not tested |
| `status.notSupported` | Not supported |

## Cover

| Key | Text |
|---|---|
| `cover.installed` | Installed |
| `cover.notInstalled` | Not installed |
| `cover.installing` | Installing, %d%% |
| `cover.running` | Playing now |

## Game page

| Key | Text |
|---|---|
| `game.back` | Games |
| `game.play` | Play |
| `game.stop` | Stop |
| `game.stop.hint` | Stop quits the game without saving. Quit from the game's own menu when you can. |
| `game.install` | Install in Steam |
| `game.install.hint` | Steam opens its install window. The download runs in Steam, and this page shows its progress. |
| `game.installing` | Installing in Steam, %@ of %@ |
| `game.installing.show` | Show in Steam |
| `game.starting` | Starting |
| `game.starting.detail` | Restarting Steam with the settings for games |
| `game.running` | Playing since %@ |
| `game.more` | More |

## Game page, More menu

| Key | Text |
|---|---|
| `game.menu.files` | Show game files in Finder |
| `game.menu.log` | Show log |
| `game.menu.bottle` | Open its bottle |
| `game.menu.store` | Open store page |
| `game.menu.report` | Report a problem |
| `game.menu.uninstall` | Uninstall in Steam |

## Game page

| Key | Text |
|---|---|
| `game.compat.title` | Does it run? |
| `game.compat.works` | Runs in tannin. All checks passed in the last test. |
| `game.compat.issues` | Runs in tannin, with these known problems. |
| `game.compat.fails` | Did not run in the last test. |
| `game.compat.untested` | Nobody has tested this game in tannin yet. It may run. If you try it, report the result so the next player knows. |
| `game.compat.lastTest` | Last test %@ on %@, tannin %@ |
| `game.compat.report` | Report a result |
| `game.anticheat.title` | Anti-cheat |
| `game.anticheat.none` | Steam lists no anti-cheat for this game |
| `game.anticheat.user` | %@, which runs inside the game |
| `game.anticheat.kernel` | %@, kernel level |
| `game.online.title` | Play with friends |
| `game.online.body` | Friends on Windows see you in Steam like any other player. To join or invite them, open the Steam friends list or start the game with Play with friends. Both keep the friends list working during the game, and the game can run slower than with Play. |
| `game.online.friends` | Open Steam friends |
| `game.online.play` | Play with friends |
| `game.online.solo` | The Steam friends list may not respond while the game runs with Play. To join or invite friends, quit the game and use Play with friends. |
| `game.online.running` | The Steam friends list works during this game. Invites and Join Game open in Steam as usual. |
| `game.online.stuck` | If the Steam window stops responding, quit the game. tannin restarts Steam when the game ends. |
| `game.running.friends` | Playing with friends since %@ |
| `game.online.guide` | How joining works |
| `game.details.title` | Details |
| `game.details.store` | Store |
| `game.details.size` | Size on disk |
| `game.details.bottle` | Bottle |
| `game.details.graphics` | Graphics |
| `game.details.graphics.value` | %@ for Direct3D %@, from the tannin game list |

## Game page, not supported

| Key | Text |
|---|---|
| `game.notSupported.title` | This game cannot run in tannin |
| `game.notSupported.body` | %@ uses %@, a kernel-level anti-cheat. It needs a driver inside Windows itself, and a Mac cannot load it. tannin does not work around anti-cheat. |
| `game.notSupported.other` | Other ways to play |
| `game.notSupported.mac` | %@ has a Mac version. Install it with the Mac Steam app. |
| `game.notSupported.stream` | GeForce NOW lists %@. It runs the Windows version on Nvidia's computers and needs a GeForce NOW account. |
| `game.notSupported.none` | tannin knows no Mac version or streaming service for this game. |

## Game page, does not run

| Key | Text |
|---|---|
| `game.fails.install` | Install anyway |

## Game page, error

| Key | Text |
|---|---|
| `game.crashed.title` | %@ closed unexpectedly |
| `game.crashed.body` | The game stopped after %@. The log shows the last messages before it closed. |
| `game.crashed.log` | Show log |
| `game.crashed.again` | Play again |

## Add game sheet

| Key | Text |
|---|---|
| `addGame.title` | Add a game |
| `addGame.tab.list` | From the game list |
| `addGame.tab.program` | Windows program |
| `addGame.search` | Search the tannin game list |
| `addGame.search.hint` | Each game shows whether it runs before you buy or download it. |
| `addGame.row.owned` | In your library |
| `addGame.row.store` | Show in Steam |
| `addGame.row.install` | Install |
| `addGame.row.anticheat.none` | No anti-cheat listed |
| `addGame.row.anticheat.user` | Anti-cheat %@ |
| `addGame.row.anticheat.kernel` | Anti-cheat %@, kernel level. A Mac cannot load it. |

## Game page

| Key | Text |
|---|---|
| `game.store.hint` | You do not own this game yet. Buy or download it in Steam, and it appears in your games. |
| `game.store.back` | Add game |

## Add game sheet

| Key | Text |
|---|---|
| `addGame.program.body` | Choose a setup file or a program you already have. tannin runs it in a bottle and adds it to your games. |
| `addGame.program.choose` | Choose file |
| `addGame.program.drop` | Or drop an .exe or .msi file here |
| `addGame.program.bottle` | Bottle |
| `addGame.program.newBottle` | New bottle |
| `addGame.program.add` | Add |
| `addGame.cancel` | Cancel |

## Play with friends sheet

| Key | Text |
|---|---|
| `friends.title` | Playing with friends on Windows |
| `friends.s1` | To join a friend, click Open Steam friends on the game page. Right-click the friend and choose Join Game, or accept their invite. Steam starts the game. |
| `friends.s2` | To host or invite, click Play with friends. The game starts and the Steam friends list stays usable. Invite friends from the list or from the game's own menu. |
| `friends.s3` | In both ways the game runs without the faster sync setting, which hangs the Steam window. The game can run slower than with Play. |
| `friends.s4` | If macOS asks whether the game may accept incoming network connections, choose Allow. Without it, friends cannot join a game you host. |
| `friends.s5` | If macOS asks for the microphone, choose Allow to talk in the game's voice chat. |
| `friends.done` | Done |

## Steam page

| Key | Text |
|---|---|
| `steam.title` | Steam |
| `steam.status.running` | Steam is running |
| `steam.status.off` | Steam is not running |
| `steam.status.missing` | Steam is not installed |
| `steam.missing.body` | Install the Windows version of Steam to play your Steam games with friends. |
| `steam.open` | Open Steam |
| `steam.quit` | Quit Steam |
| `steam.install` | Install Steam |
| `steam.info.version` | Steam version |
| `steam.info.tested` | Tested by tannin %@ |
| `steam.info.untested` | Steam updated itself to a version tannin has not tested yet. If something breaks, repair Steam. |
| `steam.info.bottle` | Bottle |
| `steam.info.games` | Games installed |

## Steam page, error

| Key | Text |
|---|---|
| `steam.broken.title` | The Steam window stays black |
| `steam.broken.body` | This can happen after a Steam update. Repair sets Steam up again with settings that work. Your games and your sign-in stay. |

## Steam page

| Key | Text |
|---|---|
| `steam.repair` | Repair Steam |
| `steam.repairing` | Repairing Steam |
| `steam.repair.hint` | Use this when the Steam window is black, empty or does not open. |

## Bottles

| Key | Text |
|---|---|
| `bottles.title` | Bottles |
| `bottles.intro` | A bottle is a separate Windows setup with its own programs and settings. Steam and its games share one bottle. |

## Bottles, empty

| Key | Text |
|---|---|
| `bottles.empty.title` | No bottles yet |
| `bottles.empty.body` | tannin makes a bottle when you install Steam or add a Windows program. |

## Bottles

| Key | Text |
|---|---|
| `bottles.new` | New bottle |
| `bottles.row` | %d programs, %@ |

## Bottle page

| Key | Text |
|---|---|
| `bottle.programs` | Programs |
| `bottle.settings` | Settings |
| `bottle.windows` | Windows version |
| `bottle.graphics` | Graphics |
| `bottle.graphics.auto` | Picked per game from the tannin game list |
| `bottle.retina` | High resolution |
| `bottle.retina.hint` | Sharper text and images on a Retina display. Some games run slower with it. |
| `bottle.engine` | Engine |
| `bottle.size` | Size on disk |
| `bottle.location` | Location |
| `bottle.finder` | Show in Finder |
| `bottle.run` | Run a program |
| `bottle.delete` | Delete bottle |

## Delete bottle alert

| Key | Text |
|---|---|
| `bottle.delete.title` | Delete the bottle "%@"? |
| `bottle.delete.body` | This deletes %@ with every program and save file in it. You cannot undo this. Games that use Steam Cloud keep their saves in your Steam account. |
| `bottle.delete.confirm` | Delete bottle |
| `bottle.delete.cancel` | Cancel |

## New bottle sheet

| Key | Text |
|---|---|
| `bottle.new.title` | New bottle |
| `bottle.new.name` | Name |
| `bottle.new.windows` | Windows version |
| `bottle.new.create` | Create |
| `bottle.new.creating` | Making the bottle |

## Log sheet

| Key | Text |
|---|---|
| `log.title` | Log of %@ |
| `log.copy` | Copy log |
| `log.save` | Save as file |
| `log.report` | Report a problem |
| `log.report.hint` | Report a problem opens a new issue on GitHub in your browser, with the log and your Mac model filled in. You read it and choose whether to send it. |
| `log.close` | Close |

## Update window

| Key | Text |
|---|---|
| `update.app.title` | A new version of tannin is ready |
| `update.app.body` | tannin %@. You have %@. |
| `update.app.notes` | What is new |
| `update.app.install` | Install and restart |
| `update.app.later` | Later |
| `update.app.skip` | Skip this version |
| `update.app.auto` | Install updates automatically |
| `update.app.wait` | A game is running. tannin installs the update when you quit the game. |

## Engine update banner

| Key | Text |
|---|---|
| `update.engine.banner` | A new engine is ready. It installs when no game is running. |
| `update.engine.install` | Install now |
| `update.engine.installing` | Installing the new engine |

## Update error

| Key | Text |
|---|---|
| `update.failed.title` | The update did not install |
| `update.failed.body` | Its signature is different from tannin's update key, so tannin did not install it. Your current version still works. |
| `update.failed.web` | Download from the website |

## Settings

| Key | Text |
|---|---|
| `settings.general` | General |
| `settings.engine` | Engine |
| `settings.updates` | Updates |
| `settings.advanced` | Advanced |

## Settings, General

| Key | Text |
|---|---|
| `settings.general.showUnsupported` | Show games that cannot run in tannin |
| `settings.general.startSteam` | Start Steam when tannin opens |
| `settings.general.quitSteam` | Quit Steam when tannin quits |

## Settings, Engine

| Key | Text |
|---|---|
| `settings.engine.installed` | Installed engine |
| `settings.engine.contents` | Wine with DXMT, DXVK and MoltenVK |
| `settings.engine.redownload` | Download the engine again |
| `settings.engine.sources` | Source code of this engine |

## Settings, Updates

| Key | Text |
|---|---|
| `settings.updates.auto` | Check for tannin updates automatically |
| `settings.updates.data` | Update the game list every day |
| `settings.updates.check` | Check now |
| `settings.updates.last` | Last checked %@ |
| `settings.updates.list` | Game list from %@ |

## Settings, Advanced

| Key | Text |
|---|---|
| `settings.advanced.debug` | Write detailed engine logs |
| `settings.advanced.debug.hint` | Detailed logs are large and can make games slower. Turn this on when you report a problem. |
| `settings.advanced.logs` | Show logs in Finder |
| `settings.advanced.setup` | Run setup again |

## VoiceOver

| Key | Text |
|---|---|
| `ax.cover` | %@, %@, %@ |
| `ax.badge` | Compatibility, %@ |
| `ax.progress` | %@, %d percent |
| `ax.steamRow` | Steam, %@ |
| `ax.appIcon` | tannin |
| `ax.stepDone` | %@, done |
| `ax.stepNow` | %@, in progress |
| `ax.stepNext` | %@, not started |
