# Copy

Every label, message and button of Tannin, by screen. This file is written by the prototype
(`swift run TanninPrototype --write-docs ..`) from `prototype/Sources/TanninPrototype/Copy.swift`,
so the prototype shows the same text. `%@` is a value put in at run time, `%d` a number.
The app shows the typographic forms of the straight quotes and apostrophes in this file, as macOS does: \u201C and \u201D around a quoted value, and \u2019 in words such as can't.
Buttons carry no ellipsis, the owner's decision of 2026-12-09, because in a toolbar it read as a title cut short. Menu items keep it, as macOS writes them.


## Disk image window

| Key | Text |
|---|---|
| `dmg.step1` | Drag Tannin to Applications. |
| `dmg.step2` | Open Tannin and click Done on the macOS warning. |
| `dmg.step3` | Go to System Settings > Privacy & Security and click Open Anyway. |

## First open guide

The steps follow Apple's support page https://support.apple.com/en-us/102445, where the warning comes back with an Open button after the password.

| Key | Text |
|---|---|
| `openAnyway.title` | Opening Tannin for the first time |
| `openAnyway.why` | macOS blocks Tannin because Apple hasn't checked it for malware. |
| `openAnyway.s1` | Open Tannin from Applications and click Done on the macOS warning. |
| `openAnyway.s2` | In System Settings, click Privacy & Security in the sidebar. |
| `openAnyway.s3` | Scroll down to Security and click Open Anyway. |
| `openAnyway.s4` | Enter your login password and click OK. |
| `openAnyway.after` | Click Open when the warning appears again. |
| `openAnyway.managed` | If a system administrator manages your Mac, the Open Anyway button may not appear. |

## Setup window

| Key | Text |
|---|---|
| `setup.window.title` | Set up Tannin |

## Setup, welcome

| Key | Text |
|---|---|
| `setup.welcome.title` | Tannin |
| `setup.welcome.body` | Setup downloads the engine and installs Steam in about 30 minutes. |
| `setup.welcome.time` |  |
| `setup.welcome.start` | Start Setup |
| `setup.welcome.footnote` | Games with kernel-level anti-cheat don't run in Tannin. |

## Setup, checks

| Key | Text |
|---|---|
| `setup.checks.title` | Checking requirements |
| `setup.checks.macos.ok` | macOS %@ |
| `setup.checks.rosetta.ok` | Rosetta is installed |
| `setup.checks.rosetta.missing` | Rosetta isn't installed |
| `setup.checks.rosetta.button` | Install Rosetta |
| `setup.checks.rosetta.hint` | Tannin installs Rosetta in the background. |
| `setup.checks.ok` | Ready |
| `setup.checks.missing` | Missing |
| `setup.checks.disk.ok` | %@ free, about %@ needed |
| `setup.checks.disk.low` | Only %@ free, about %@ needed |
| `setup.checks.continue` | Download Engine |

## Setup, every page

| Key | Text |
|---|---|
| `setup.back` | Back |

## Setup, engine

| Key | Text |
|---|---|
| `setup.engine.title` | Downloading the engine |
| `setup.engine.body` |  |
| `setup.engine.progress` | %@ of %@ |
| `setup.engine.remaining` | About %@ remaining |
| `setup.engine.verifying` | Checking the download |
| `setup.engine.unpacking` | Unpacking the engine |
| `setup.engine.pause` | Pause |
| `setup.engine.resume` | Resume |
| `setup.engine.cancel` | Cancel |
| `setup.engine.done` | Engine installed |
| `setup.engine.done.next` |  |
| `setup.engine.done.continue` | Continue |

## Setup, engine error

| Key | Text |
|---|---|
| `setup.engine.network.title` | Download interrupted |
| `setup.engine.network.body` | Check your internet connection and try again. |
| `setup.engine.retry` | Try Again |
| `setup.engine.disk.title` | Not enough free space |
| `setup.engine.disk.body` | The engine needs %@ of free space. |
| `setup.engine.disk.button` | Open Storage Settings |
| `setup.engine.check.title` | The download is damaged |
| `setup.engine.check.body` | Tannin deleted the damaged file. |
| `setup.engine.check.button` | Download Again |
| `setup.engine.blocked.title` | macOS blocked part of the engine |
| `setup.engine.blocked.body` | Click Open Anyway next to %@ in Privacy & Security. |
| `setup.engine.blocked.button` | Open Privacy & Security |
| `setup.engine.blocked.retry` | Check Again |

## Setup, Steam

| Key | Text |
|---|---|
| `setup.steam.offer.title` | Install Steam? |
| `setup.steam.offer.body` | Sign in with your existing Steam account after the install. |
| `setup.steam.offer.install` | Install Steam |
| `setup.steam.offer.skip` | Not Now |
| `setup.steam.offer.note` | You can install Steam later from the sidebar. |
| `setup.steam.installing.title` | Installing Steam |
| `setup.steam.step.bottle` | Create a bottle for Steam |
| `setup.steam.step.bottle.doing` | creating a bottle for Steam |
| `setup.steam.step.download` | Download the Steam installer |
| `setup.steam.step.download.doing` | downloading the Steam installer |
| `setup.steam.step.install` | Run the Steam installer |
| `setup.steam.step.install.doing` | running the Steam installer |
| `setup.steam.step.firstStart` | Update Steam |
| `setup.steam.step.firstStart.doing` | updating Steam |
| `setup.steam.firstStart.note` | Steam's first update takes 15 to 25 minutes. Don't close its window, even if it looks frozen. |
| `setup.steam.elapsed` | Running for %@ |
| `setup.steam.restarted` | Tannin restarted Steam to finish its update. |

## Setup, Steam sign-in

| Key | Text |
|---|---|
| `setup.steam.signIn.title` | Sign in to Steam |
| `setup.steam.signIn.body` |  |
| `setup.steam.signIn.waiting` | Waiting for you to sign in |
| `setup.steam.signIn.show` | Show Steam Window |
| `setup.steam.signIn.later` | Sign In Later |

## Setup, Steam sign-in, and Steam page

| Key | Text |
|---|---|
| `macSteam.warning` | Steam can't connect while Steam for Mac is open. |
| `macSteam.quit` | Quit Steam for Mac |

## Setup, Steam error

| Key | Text |
|---|---|
| `setup.steam.failed.title` | Couldn't install Steam |
| `setup.steam.failed.body` | Setup stopped while %@. |
| `setup.steam.failed.network` | Check your internet connection and try again. |
| `setup.steam.failed.update` | Steam quit or its window didn't load. |
| `setup.steam.failed.other` |  |
| `setup.steam.failed.retry` | Try Again |
| `setup.steam.failed.skip` | Skip Steam |

## Setup, done

| Key | Text |
|---|---|
| `setup.done.title` | Setup is complete |
| `setup.done.body` | Steam games you own are in the library. |
| `setup.done.open` | Open Library |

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
| `toolbar.addGame` | Add Game |
| `toolbar.search` | Search games |

## Games

| Key | Text |
|---|---|
| `library.title` | Games |
| `library.installed.title` | Installed |
| `library.count` | %d games |
| `library.count.one` | 1 game |

## Games, empty

| Key | Text |
|---|---|
| `library.empty.title` | No games |
| `library.empty.body` | Games you own appear here. |
| `library.empty.installSteam` | Install Steam |
| `library.empty.addProgram` | Add Game |

## Games, loading

| Key | Text |
|---|---|
| `library.loading` | Loading library |

## Games, error

| Key | Text |
|---|---|
| `library.error.title` | Can't load the library |
| `library.error.body` | Sign in to Steam and wait for any update to finish. |
| `library.error.openSteam` | Open Steam |

## Games, search

The search pair is the default text of SwiftUI's `ContentUnavailableView.search`, as https://useyourloaf.com/blog/content-unavailable-views/ shows it rendered.

| Key | Text |
|---|---|
| `library.search.none` | No results for "%@" |
| `library.search.hint` | Check the spelling or try a new search. |
| `library.search.add` | Search All Games |

## Games

| Key | Text |
|---|---|
| `library.unsupportedHidden` | %d unsupported games hidden |
| `library.unsupportedHidden.one` | 1 unsupported game hidden |

## Status badge

| Key | Text |
|---|---|
| `status.works` | Works |
| `status.issues` | Playable |
| `status.fails` | Broken |
| `status.untested` | Untested |
| `status.notSupported` | Not supported |
| `status.works.help` | Runs well. |
| `status.issues.help` | Runs, with known problems. |
| `status.fails.help` | Doesn't run. |
| `status.untested.help` | No test results yet. |
| `status.notSupported.help` | Uses kernel-level anti-cheat, which Tannin can't run. |

## Cover

| Key | Text |
|---|---|
| `cover.installed` | Installed |
| `cover.notInstalled` | Not installed |
| `cover.installing` | %d%% installed |
| `cover.running` | Running |

## Game page

| Key | Text |
|---|---|
| `game.back` | Games |
| `game.play` | Play |
| `game.stop` | Stop |
| `game.stop.hint` | Save your progress in the game first. |
| `game.install` | Install in Steam |
| `game.install.hint` | Choose an install location in Steam's install window. |
| `game.installing` | %@ of %@ downloaded in Steam |
| `game.installing.show` | Show in Steam |
| `game.starting` | Starting |
| `game.starting.detail` | Restarting Steam with this game's settings |
| `game.running` | Playing since %@ |
| `game.more` | More |

## Game page, More menu

| Key | Text |
|---|---|
| `game.menu.files` | Show Game Files in Finder |
| `game.menu.log` | Show Log |
| `game.menu.bottle` | Open Bottle |
| `game.menu.store` | Open Store Page |
| `game.menu.report` | Report a Problem |
| `game.menu.uninstall` | Uninstall in Steam |

## Game page

| Key | Text |
|---|---|
| `game.compat.title` | Compatibility |
| `game.compat.works` |  |
| `game.compat.issues` | Known problems |
| `game.compat.issue.help` | Known problem |
| `game.compat.fails` |  |
| `game.compat.untested` |  |
| `game.compat.lastTest` | Last tested %@ |
| `game.compat.lastTest.mac` | Last tested %@ on an %@ |
| `game.compat.report` | Report a Result |
| `game.anticheat.title` | Anti-cheat |
| `game.anticheat.none` | None listed |
| `game.anticheat.user` | User-level anti-cheat %@ |
| `game.anticheat.kernel` | Kernel-level anti-cheat %@ |
| `game.online.title` | Play with friends |
| `game.online.body` |  |
| `game.online.friends` | Open Friends List |
| `game.online.play` | Play with Friends |
| `game.online.solo` | The friends list doesn't respond when the game starts with Play. |
| `game.online.running` | Invite friends from the friends list or the game's menu. |
| `game.online.stuck` | If the Steam window freezes, stop the game to restart Steam. |
| `game.running.friends` | Playing with friends since %@ |
| `game.online.guide` | How to Play with Friends |
| `game.details.title` | Details |
| `game.details.store` | Store |
| `game.details.size` | Size on disk |
| `game.details.bottle` | Bottle |
| `game.details.graphics` | Graphics |
| `game.details.graphics.value` | %@ for Direct3D %@ |
| `game.macApp` | Keep in Applications |
| `game.metalFX` | Upscale with MetalFX |
| `metalFX.info` | Tannin runs the game at a lower resolution for a higher frame rate, and MetalFX upscales it to fit the screen. Calibrate finds the highest resolution that runs smoothly on this Mac and this screen. |
| `metalFX.warning` | If the picture shows glitches, turn MetalFX off for that game. |
| `metalFX.size` | %@ × %@ |
| `metalFX.step` | %@ (%d%%) |
| `metalFX.step.full` | %@ (full) |
| `game.metalFX.use.upscaled` | Renders at %@, upscaled to %@. |
| `game.metalFX.use.full` | Runs at full resolution, %@. |
| `game.metalFX.from.tannin` | Tannin's default. Not calibrated. |
| `game.metalFX.from.mac` | From this Mac's calibration. The game isn't calibrated. |
| `game.metalFX.from.macByHand` | From Settings. The game isn't calibrated. |
| `game.metalFX.from.game` | Calibrated, %@ fps measured. |
| `game.metalFX.from.gameByHand` | Set by hand. |
| `game.metalFX.calibratedOther` | The calibration chose %@. |
| `game.metalFX.changed.screen` | Calibrated on another screen. Calibrate again for this one. |
| `game.metalFX.changed.engine` | The engine has changed since the calibration. |
| `game.metalFX.changed.gpu` | Calibrated on another Mac. |
| `game.metalFX.open` | Tannin keeps counting until you quit the game, and measures again in a place that's heavier. |
| `game.metalFX.heavier` | Since then the game ran at %@ fps in a heavier place, %@ ms GPU a frame instead of %@. Calibrate again and play there. |
| `game.metalFX.manual.title` | Automatic calibration isn't possible for this game on this screen. |
| `game.metalFX.manual.why` | The game sets its resolution itself, %@. |
| `game.metalFX.manual.scene` | The window and its text are drawn at %@. The game sets the size of its 3D scene itself, %@. |
| `game.metalFX.manual.measured` | %@ fps measured. |
| `game.metalFX.manual.keep` | The game needs no change. |
| `game.metalFX.manual.keep.higher` | At the resolution closest to %@ it would run at about %@ fps, estimated from the measured GPU time. |
| `game.metalFX.manual.keep.processor` | The GPU has time left, so a lower resolution wouldn't make it faster. |
| `game.metalFX.manual.choose` | In the game's settings, choose the resolution closest to %@ once. Estimated from the measured GPU time, it runs at about %@ fps there. |
| `game.metalFX.manual.upscales` | MetalFX upscales %@ to %@. |
| `game.metalFX.manual.lower` | If the game isn't smooth, choose the one closest to %@. |
| `game.metalFX.manual.higher` | If it's smooth and looks soft, choose the one closest to %@. |
| `game.metalFX.calibrate` | Calibrate |
| `game.metalFX.calibrate.title` | Calibrate %@? |
| `game.metalFX.calibrate.body` | Tannin measures the frame rate at full resolution while you play, then at lower resolutions until the game runs smoothly. Most games need 1 to 3 starts of about 2 minutes. Go straight into the game, to a busy place, and use the same place each time. Don't stay in a menu. Tannin doesn't change the game's settings. |
| `game.metalFX.calibrate.confirm` | Play and Calibrate |
| `game.metalFX.calibrate.cancel` | Cancel |
| `game.metalFX.calibrating` | Calibrating |
| `game.metalFX.calibrate.stop` | Stop Calibrating |
| `game.metalFX.next` | Measured %@ fps at %@. Next is %@. |
| `game.metalFX.next.kept` | The game didn't change to %@. It drew its 3D scene at %@, at %@ fps, so this doesn't count. Next is %@. |
| `game.metalFX.next.moved` | The game is on another screen than the main one. Next is %@, the full resolution of that screen. |
| `game.metalFX.next.save` | Save your game, restart it and go back to the same place. |
| `game.metalFX.next.restart` | Restart at %@ |
| `game.metalFX.next.start` | Play at %@ |
| `game.metalFX.next.restarting` | Restarting at %@ |
| `game.metalFX.line.start` | %@ · first minute of play · %d of %d seconds · %@ fps |
| `game.metalFX.line.steady` | %@ · waiting for a steady frame rate · %d of %d seconds · %@ fps |
| `game.metalFX.line.measure` | %@ · measuring · %d of %d seconds · %@ fps |
| `game.metalFX.line.play` | Be in the game itself, in a busy place. A menu, a pause or a loading screen gives a wrong result. |
| `game.metalFX.line.scene` | %@, 3D scene at %@ |
| `game.metalFX.line.done` | %@ · measured |
| `game.metalFX.status.waiting` | Waiting for the game's first frames |
| `game.metalFX.status.notMeasured` | The game isn't being measured. Quit it and start it with Play in Tannin. |
| `game.metalFX.status.nothing` | The game hasn't drawn anything for %d seconds. If its window stays empty, click Stop and start it again. |
| `game.metalFX.status.still` | The game hasn't drawn a new picture for %d minutes. Go back to it. If it stands still, click Stop and start it again. |
| `game.metalFX.status.little` | The game is drawing too little to measure. Go on to a place in the game. |
| `game.metalFX.status.paused` | Paused. Go back to the game to continue. |
| `game.metalFX.progress` | Show Progress |
| `game.metalFX.progress.title` | Calibrating %@ |
| `game.metalFX.progress.intro` | Tannin looks for the highest resolution that keeps %@ fps. It starts at full resolution and goes down. |
| `game.metalFX.progress.measureNow` | Measure Now |
| `game.metalFX.progress.measureNow.info` | Skips the wait for a steady frame rate. |
| `game.metalFX.progress.requested` | Measuring starts when you go back to the game |
| `game.metalFX.progress.notRunning` | The game isn't running. Calibration continues the next time you play it. |
| `game.metalFX.check.done` | %@ fps, GPU %@ ms per frame, over %d seconds |
| `game.metalFX.check.smooth` | Smooth |
| `game.metalFX.check.slow` | Not smooth |
| `game.metalFX.check.kept` | Doesn't count. The game kept drawing its 3D scene at %@, at %@ fps. |
| `game.metalFX.check.scene` | 3D scene drawn at %@ |
| `game.metalFX.check.close` | Within 10%% of the last calibration, %@ fps, so its result stays. |
| `game.metalFX.check.next` | Next |
| `game.metalFX.data` | Show Measurements |
| `game.metalFX.data.chart` | Frame rate over time |
| `game.metalFX.data.samples` | Every second |
| `game.metalFX.data.files` | Show Files |
| `game.metalFX.data.time` | Time |
| `game.metalFX.data.fps` | Frame rate |
| `game.metalFX.data.gpu` | GPU ms |
| `game.metalFX.data.passes` | Render passes |
| `game.metalFX.data.size` | Resolution |
| `game.metalFX.data.scene` | 3D scene |
| `game.metalFX.data.counted` | Counted |
| `game.metalFX.data.yes` | Yes |
| `game.metalFX.data.no` | No |
| `metalFX.details` | Calibration Details |
| `metalFX.details.done` | Done |
| `metalFX.details.mac.title` | Calibration details |
| `metalFX.details.game.title` | Calibration details for %@ |
| `metalFX.details.date` | Last calibrated |
| `metalFX.details.engine` | Engine |
| `metalFX.details.gpu` | GPU |
| `metalFX.details.screen` | Display |
| `metalFX.details.screen.value` | %@ at %@ Hz |
| `metalFX.details.target` | Smooth from |
| `metalFX.details.fps` | %@ fps |
| `metalFX.details.ms` | %@ ms |
| `metalFX.details.tried` | Resolutions measured |
| `metalFX.details.asked` | Asked for %@ |
| `metalFX.details.step` | %@ fps, GPU %@ ms, slowest 1%% at %@ fps |
| `metalFX.details.moving` | The frame rate kept changing, the middle of 3 minutes counts. |
| `metalFX.details.chosen` | Chosen |
| `metalFX.details.why` | Why |
| `metalFX.details.why.full` | Full resolution is smooth. |
| `metalFX.details.why.highest` | The highest resolution that is smooth. |
| `metalFX.details.why.lowest` | The game stays under %@ fps at every resolution. This is the highest one that costs at most 5%% of its frame rate. |
| `metalFX.details.why.manual` | The game sets its resolution itself. |
| `metalFX.details.why.scene` | The window and its text are smooth at full resolution. The game sets the size of its 3D scene itself. |
| `metalFX.details.not` | Not included |
| `metalFX.details.not.value` | Picture quality, the game's own settings and other places in the game. |
| `metalFX.details.macStep` | %@ ms to draw, %@ ms to upscale |
| `metalFX.details.macStep.full` | %@ ms to draw |
| `metalFX.details.macLimit` | Time for a frame |
| `metalFX.details.macWhy.scene` | The highest resolution at which this Mac draws Tannin's test scene in time. |
| `metalFX.details.macWhy.games` | The middle choice of %d games calibrated on this screen. |
| `metalFX.advanced` | Advanced |
| `metalFX.advanced.setting` | Setting |
| `metalFX.advanced.before` | Before calibration |
| `metalFX.advanced.after` | After calibration |
| `metalFX.advanced.now` | In use |
| `metalFX.advanced.upscaling` | Upscale with MetalFX |
| `metalFX.advanced.resolution` | Render resolution |
| `metalFX.advanced.on` | On |
| `metalFX.advanced.off` | Off |
| `metalFX.advanced.none` | Not calibrated |
| `metalFX.advanced.source.tannin` | Tannin's default |
| `metalFX.advanced.source.mac` | This Mac's calibration |
| `metalFX.advanced.source.macByHand` | Set by hand in Settings |
| `metalFX.advanced.source.macByHand.here` | Set by hand |
| `metalFX.advanced.source.game` | This game's calibration |
| `metalFX.advanced.source.gameByHand` | Set by hand |
| `metalFX.advanced.source.inGame` | Chosen in the game |
| `metalFX.advanced.calibrated` | Use Calibrated Value |
| `metalFX.advanced.default` | Use Default |
| `metalFX.advanced.hint` | A value set by hand stays until you change it. Calibration doesn't replace it. |
| `metalFX.details.byHand` | Set manually |
| `metalFX.details.byHand.no` | No |
| `metalFX.details.byHand.yes` | Yes |
| `metalFX.details.unknown` | Not recorded |

## Game page, not supported

| Key | Text |
|---|---|
| `game.notSupported.title` | This game doesn't run in Tannin |
| `game.notSupported.body` | %@ uses the kernel-level anti-cheat %@. |
| `game.notSupported.other` | Other ways to play |
| `game.notSupported.none` | None found |

## Game page, does not run

| Key | Text |
|---|---|
| `game.fails.install` | Install Anyway |

## Game page, error

| Key | Text |
|---|---|
| `game.crashed.title` | %@ quit unexpectedly |
| `game.crashed.body` | The game ran for %@. |
| `game.crashed.log` | Show Log |
| `game.crashed.again` | Play Again |
| `game.notStarted.title` | %@ didn't start |

## Add game sheet

| Key | Text |
|---|---|
| `addGame.title` | Add game |
| `addGame.tab.list` | All Games |
| `addGame.tab.program` | From a File |
| `addGame.search` | Search all games |
| `addGame.search.hint` | Search for a game to see if it runs before you buy it. |
| `addGame.row.owned` | In library |
| `addGame.row.store` | Open Store Page |
| `addGame.row.install` | Install |
| `addGame.row.anticheat.none` |  |
| `addGame.row.anticheat.user` | User-level anti-cheat %@ |
| `addGame.row.anticheat.kernel` | Kernel-level anti-cheat %@ |

## Game page

| Key | Text |
|---|---|
| `game.store.hint` | Not in library |
| `game.store.back` | Add Game |

## Add game sheet

| Key | Text |
|---|---|
| `addGame.program.body` | Choose the game's installer or program and the bottle to run it in. |
| `addGame.program.choose` | Choose File |
| `addGame.program.drop` | Or drop an .exe, .msi or .bat file here |
| `addGame.program.bottle` | Bottle |
| `addGame.program.newBottle` | New Bottle |
| `addGame.program.add` | Add |
| `addGame.cancel` | Cancel |
| `addGame.program.pick.title` | Choose a program to add to the library |
| `addGame.program.pick.none` | Tannin didn't find a new program in the bottle. Choose the program the installer added. |
| `addGame.program.pick.add` | Add to Library |
| `addGame.program.pick.skip` | Skip |

## Play with friends sheet

| Key | Text |
|---|---|
| `friends.title` | Play with friends |
| `friends.s1` | Click Open Friends List on the game page. Right-click a friend and choose Join Game, or accept their invite. |
| `friends.s2` | Host a game with the Play with Friends button, then send invites. |
| `friends.s3` | Use the friends list window to chat during a game. |
| `friends.s4` | Click Allow when macOS asks about incoming network connections, or friends can't join your game. |
| `friends.s5` | Allow the microphone too if the game has voice chat. |
| `friends.done` | Done |

## Steam page

| Key | Text |
|---|---|
| `steam.title` | Steam |
| `steam.status.running` | Steam is running |
| `steam.open.wait` | Stop the game to open Steam. |
| `steam.status.off` | Steam isn't running |
| `steam.status.missing` | Steam isn't installed |
| `steam.missing.body` |  |
| `steam.open` | Open Steam |
| `steam.quit` | Quit Steam |
| `steam.install` | Install Steam |
| `steam.info.version` | Steam version |
| `steam.info.bottle` | Bottle |
| `steam.info.games` | Games installed |
| `steam.engine.missing` | Not installed |
| `steam.engine.settingUp` | Being set up |
| `steam.engine.installed` | Installed |
| `steam.engine.running` | Running |
| `steam.other.game` | Stop %@ first |
| `steam.other.game.unknown` | the running game |
| `steam.other.game.body` | Only one Steam runs at a time, and the game needs the one it started from. |
| `steam.macApp` | Keep in Applications |

## Steam page, error

| Key | Text |
|---|---|
| `steam.broken.title` | Steam shows a black window |
| `steam.broken.body` |  |

## Steam page

| Key | Text |
|---|---|
| `steam.repair` | Repair Steam |
| `steam.repairing` | Repairing Steam |
| `steam.repair.hint` | Reinstalls Steam in its bottle. |
| `steam.repair.stopFailed` | Tannin couldn't quit Steam |
| `steam.repair.stopFailed.body` | Quit Steam, then click Repair Steam again. |

## Bottles

| Key | Text |
|---|---|
| `bottles.title` | Bottles |
| `bottles.intro` | A bottle is a separate Windows setup with its own programs and settings. |

## Bottles, empty

| Key | Text |
|---|---|
| `bottles.empty.title` | No bottles |
| `bottles.empty.body` | Install Steam to create your first bottle. |

## Bottles

| Key | Text |
|---|---|
| `bottles.new` | New Bottle |
| `bottles.row` | %d programs · %@ |
| `bottles.row.one` | 1 program · %@ |

## Bottle page

| Key | Text |
|---|---|
| `bottle.programs` | Programs |
| `bottle.settings` | Settings |
| `bottle.windows` | Windows version |
| `bottle.graphics` | Graphics |
| `bottle.graphics.auto` | Automatic |
| `bottle.retina` | Use high-resolution mode |
| `bottle.retina.hint` |  |
| `bottle.engine` | Engine |
| `bottle.size` | Size on disk |
| `bottle.location` | Location |
| `bottle.finder` | Show in Finder |
| `bottle.run` | Run Program |
| `bottle.delete` | Delete Bottle |

## Delete bottle alert

| Key | Text |
|---|---|
| `bottle.delete.title` | Delete the bottle "%@"? |
| `bottle.delete.body` | You'll lose the programs and save files in this bottle. You can't undo this action. |
| `bottle.delete.confirm` | Delete |
| `bottle.delete.cancel` | Cancel |

## Bottle errors

| Key | Text |
|---|---|
| `bottle.run.failed` | Couldn't run %@ |
| `bottle.run.exitCode` | The program ended with exit code %d. |
| `bottle.delete.failed` | Couldn't delete the bottle |
| `bottle.save.failed` | Couldn't save the bottle's settings |
| `alert.ok` | OK |

## New bottle sheet

| Key | Text |
|---|---|
| `bottle.new.title` | New bottle |
| `bottle.new.name` | Name |
| `bottle.new.windows` | Windows version |
| `bottle.new.create` | Create |
| `bottle.new.creating` | Creating bottle |
| `bottle.new.failed` | Couldn't create the bottle |

## Log sheet

| Key | Text |
|---|---|
| `log.title` | %@ log |
| `log.copy` | Copy Log |
| `log.save` | Save Log |
| `log.report` | Report a Problem |
| `log.report.hint` | Opens a GitHub issue with your Mac's chip, macOS version, Tannin version and latest log filled in. |
| `log.close` | Close |
| `log.empty` | No log yet |

## Update window

| Key | Text |
|---|---|
| `update.app.title` | Update available |
| `update.app.body` | Tannin %@ is available. Install it now? |
| `update.app.notes` | What's new |
| `update.app.install` | Install and Relaunch |
| `update.app.later` | Remind Me Later |
| `update.app.skip` | Skip This Version |
| `update.app.auto` | Install updates automatically |
| `update.app.wait` | Stop the game to install the update. |

## Engine update banner

| Key | Text |
|---|---|
| `update.engine.banner` | New engine available |
| `update.engine.install` | Install Now |
| `update.engine.installing` | Installing the new engine |

## Update error

| Key | Text |
|---|---|
| `update.failed.title` | Update failed |
| `update.failed.body` | Tannin couldn't verify the update. |
| `update.failed.web` | Open Website |

## Settings

| Key | Text |
|---|---|
| `settings.general` | General |
| `settings.graphics` | Graphics |
| `settings.engine` | Engine |
| `settings.updates` | Updates |
| `settings.advanced` | Advanced |

## Settings, General

| Key | Text |
|---|---|
| `settings.general.showUnsupported` | Show unsupported games |
| `settings.general.startSteam` | Start Steam when Tannin opens |
| `settings.general.quitSteam` | Quit Steam when Tannin quits |
| `settings.general.iconFrame` | Show a Tannin frame on Windows program icons |
| `settings.general.iconFrame.hint` | Icons change after you quit and reopen a program. |
| `settings.general.macApps` | Keep games and Steam in Applications |
| `settings.general.macApps.hint` |  |
| `settings.general.startAtLogin` | Open Tannin at login |
| `settings.general.startAtLogin.hint` | Tannin opens in the menu bar without a window. |
| `settings.general.menuBar` | Show Tannin in the menu bar |
| `settings.general.menuBar.hint` | Tannin keeps running in the menu bar when you close its window. |
| `settings.general.dock` | Show Tannin in the Dock |

## Settings, Graphics

| Key | Text |
|---|---|
| `settings.graphics.metalFX` | Upscale games with MetalFX |
| `settings.graphics.metalFX.hint` | For games that aren't calibrated and aren't set by hand. |
| `settings.graphics.metalFX.measuring` | Drawing the test scene at step %d of %d |
| `settings.graphics.metalFX.unsupported` | This Mac doesn't support MetalFX. |
| `settings.graphics.metalFX.measure` | Calibrate This Mac |
| `settings.graphics.metalFX.again` | Calibrate Again |
| `settings.graphics.metalFX.default` | Not calibrated on this screen. Tannin's default renders at %@ and upscales to %@. |
| `settings.graphics.metalFX.default.full` | Not calibrated on this screen. Tannin's default is full resolution, %@. |
| `settings.graphics.metalFX.result` | Games render at %@, upscaled to %@. |
| `settings.graphics.metalFX.result.full` | Games run at full resolution, %@. |
| `settings.graphics.metalFX.result.scene` | This Mac draws Tannin's test scene at that resolution in %@ ms of the %@ ms a frame has. A game can be lighter or heavier. Calibrate it on its page. |
| `settings.graphics.metalFX.result.games` | The middle choice of %d games calibrated on this screen. |
| `settings.graphics.metalFX.result.byHand` | Set by hand. The calibration chose %@. |
| `settings.graphics.metalFX.byHand` | Set by hand. |

## Settings, Engine

| Key | Text |
|---|---|
| `settings.engine.installed` | Installed engines |
| `settings.engine.contents` | Wine with DXMT, DXVK, MoltenVK and KosmicKrisp |
| `settings.engine.redownload` | Reinstall Engine |
| `settings.engine.sources` | View Source Code |
| `settings.engine.choice` | Engine for games |
| `settings.engine.using` | Games set to Automatic run on the %@ engine. |
| `settings.engine.intelOnly` | This Mac has an Intel processor. Every game runs on the Intel engine. |
| `settings.engine.unavailable` | This version of Tannin has no Apple silicon engine for this Mac. |

## Engine choice

| Key | Text |
|---|---|
| `engine.choice.automatic` | Automatic |
| `engine.choice.appleSilicon` | Apple silicon |
| `engine.choice.intel` | Intel |
| `engine.info.automatic` | Games run on the Intel engine, except games tested on the Apple silicon engine. |
| `engine.info.appleSilicon` | Runs Wine as Apple silicon code and translates only the game's own Intel code. Some games run faster. |
| `engine.info.intel` | Runs Wine and the game through Rosetta. |
| `engine.info.32bit` | This 32-bit game runs only on the Intel engine. |
| `engine.warning.appleSilicon` | Fewer games have been tested on this engine. If a game doesn't start or looks wrong, switch it to Intel. |

## Game page, engine

| Key | Text |
|---|---|
| `game.engine.title` | Advanced |
| `game.engine` | Engine |
| `game.engine.info` | Change the engine if this game has problems. The game then runs in a second Steam bottle on that engine. |
| `game.engine.setup.title` | Set up Steam for the %@ engine? |
| `game.engine.setup.body` | %@ runs in a second Steam bottle on this engine. Tannin copies your Steam client there, and you sign in once. Your games aren't downloaded again. |
| `game.engine.setup.confirm` | Set Up Steam |
| `game.engine.setup.cancel` | Cancel |
| `game.engine.setup.running` | Setting up Steam for the %@ engine |
| `game.engine.setup.failed` | Couldn't set up Steam for the %@ engine |
| `game.engine.signIn` | Sign in to Steam in the window that opened, then click Play again. If Steam says its service needs maintenance, click Cancel. |
| `game.vulkan` | Vulkan driver |
| `game.vulkan.automatic` | Automatic |
| `vulkan.info` | The Vulkan driver translates the game's Vulkan graphics to Metal. Games that run through DXVK use it. |
| `vulkan.info.automatic` | Tannin uses KosmicKrisp. |
| `vulkan.info.kosmicKrisp` | Mesa's Vulkan driver. It supports more Vulkan features than MoltenVK. |
| `vulkan.info.moltenVK` | The Vulkan driver most Mac games use. |
| `vulkan.warning.kosmicKrisp` | If a game crashes or looks wrong, switch it to MoltenVK. |
| `game.details.engine` | Engine |
| `game.details.vulkan` | Vulkan driver |

## Settings, Updates

| Key | Text |
|---|---|
| `settings.updates.auto` | Check for Tannin updates automatically |
| `settings.updates.install` | Install updates automatically |
| `settings.updates.install.hint` | Tannin installs a new version when no game is running, then relaunches. |
| `settings.updates.data` | Update the compatibility list every day |
| `settings.updates.check` | Check Now |
| `settings.updates.last` | Last checked %@ |
| `settings.updates.list` | Compatibility list from %@ |

## Settings, Advanced

| Key | Text |
|---|---|
| `settings.advanced.debug` | Write detailed engine logs |
| `settings.advanced.debug.hint` | Logs include the engine's debug messages and use a lot of disk space. |
| `settings.advanced.logs` | Show Logs in Finder |
| `settings.advanced.setup` | Run Setup Again |

## Menu bar

| Key | Text |
|---|---|
| `menu.game` | Game |
| `menu.about` | About Tannin |
| `menu.checkUpdates` | Check for Updates… |
| `menu.runProgram` | Run Windows Program… |
| `menu.tour` | Tannin Quick Tour |
| `menu.acknowledgements` | Acknowledgements |

## Menu bar icon

| Key | Text |
|---|---|
| `menuBar.recent` | Recently Played |
| `menuBar.play` | Installed Games |
| `menuBar.openSteam` | Open Steam |
| `menuBar.open` | Open Tannin |
| `menuBar.settings` | Settings… |
| `menuBar.quit` | Quit Tannin |

## Quick tour

Each tour body is the approved text of the screen it points at, word for word: `setup.done.body`, `addGame.search.hint`, `friends.s2`, `setup.steam.offer.note`, `bottles.intro` and `settings.general.menuBar.hint`. A step with nothing more to say than its title has no body.

The Help menu item follows Apple's "Photos Quick Tour" in the Help menu of Photos.

| Key | Text |
|---|---|
| `tour.progress` | %d of %d |
| `tour.back` | Back |
| `tour.next` | Next |
| `tour.done` | Done |
| `tour.skip` | Skip Tour |
| `tour.library.title` | Games |
| `tour.library.body` | Steam games you own are in the library. |
| `tour.addGame.title` | Add game |
| `tour.addGame.body` | Search for a game to see if it runs before you buy it. |
| `tour.play.title` | Play with friends |
| `tour.play.body` | Host a game with the Play with Friends button, then send invites. |
| `tour.steam.title` | Steam |
| `tour.steam.body` |  |
| `tour.steam.missing` | You can install Steam later from the sidebar. |
| `tour.bottles.title` | Bottles |
| `tour.bottles.body` | A bottle is a separate Windows setup with its own programs and settings. |
| `tour.menuBar.title` | Menu bar |
| `tour.menuBar.body` | Tannin keeps running in the menu bar when you close its window. |
| `tour.macApps.title` | Keep games and Steam in Applications |
| `tour.macApps.body` |  |

## About window

| Key | Text |
|---|---|
| `about.copyright` | © 2026 Phorus Group |
| `about.licence` | Tannin is free software. You can share and change it under the GNU General Public License version 3. It comes with no warranty. |
| `about.highball` | Tannin is a modified version of Highball by the Highball authors. |
| `about.credits` | Tannin is built on Wine, DXMT, DXVK, MoltenVK, Sparkle and other open source projects. The licences of Tannin and of these projects are in Tannin.app/Contents/Resources/licenses. |
| `about.names` | Tannin isn't made or endorsed by CodeWeavers, Apple, Valve or the projects it's built on. |

## VoiceOver

| Key | Text |
|---|---|
| `ax.cover` | %@, %@, %@ |
| `ax.badge` | Compatibility, %@. %@ |
| `ax.progress` | %@, %d percent |
| `ax.steamRow` | Steam, %@ |
| `ax.steamEngine` | Steam for %@, %@ |
| `ax.appIcon` | Tannin |
| `ax.menuBar` | Tannin |
| `ax.stepDone` | %@, done |
| `ax.stepNow` | %@, in progress |
| `ax.stepNext` | %@, not started |
| `ax.stepFailed` | %@, failed |
| `ax.issue` | Known problem, %@ |
| `banner.info` | Information |
| `banner.warning` | Warning |
| `banner.error` | Error |
| `step.done` | Done |
| `step.now` | In progress |
| `step.next` | Not started |
| `step.failed` | Failed |
