import Foundation

struct CopyEntry {
    let key: String
    let screen: String
    let text: String
}

private func e(_ key: String, _ screen: String, _ text: String) -> CopyEntry {
    CopyEntry(key: key, screen: screen, text: text)
}

let copyCatalog: [CopyEntry] = [
    e("dmg.step1", "Disk image window", "Drag tannin to Applications."),
    e("dmg.step2", "Disk image window", "Open tannin and click Done on the macOS warning."),
    e("dmg.step3", "Disk image window", "Go to System Settings > Privacy & Security and click Open Anyway."),

    e("openAnyway.title", "First open guide", "Opening tannin for the first time"),
    e("openAnyway.why", "First open guide", "macOS blocks tannin because Apple hasn't checked it for malware."),
    e("openAnyway.s1", "First open guide", "Open tannin from Applications and click Done on the macOS warning."),
    e("openAnyway.s2", "First open guide", "In System Settings, click Privacy & Security in the sidebar."),
    e("openAnyway.s3", "First open guide", "Scroll down to Security and click Open Anyway."),
    e("openAnyway.s4", "First open guide", "Enter your login password and click OK."),
    e("openAnyway.after", "First open guide", "Click Open when the warning appears again."),
    e("openAnyway.managed", "First open guide", "If a system administrator manages your Mac, the Open Anyway button may not appear."),

    e("setup.window.title", "Setup window", "Set up tannin"),

    e("setup.welcome.title", "Setup, welcome", "tannin"),
    e("setup.welcome.body", "Setup, welcome", "Setup downloads the engine and installs Steam in about 30 minutes."),
    e("setup.welcome.time", "Setup, welcome", ""),
    e("setup.welcome.start", "Setup, welcome", "Start Setup"),
    e("setup.welcome.footnote", "Setup, welcome", "Games with kernel-level anti-cheat don't run in tannin."),

    e("setup.checks.title", "Setup, checks", "Checking requirements"),
    e("setup.checks.macos.ok", "Setup, checks", "macOS %@"),
    e("setup.checks.rosetta.ok", "Setup, checks", "Rosetta is installed"),
    e("setup.checks.rosetta.missing", "Setup, checks", "Rosetta isn't installed"),
    e("setup.checks.rosetta.button", "Setup, checks", "Install Rosetta"),
    e("setup.checks.rosetta.hint", "Setup, checks", "Choose Install in the window macOS opens."),
    e("setup.checks.disk.ok", "Setup, checks", "%@ free, about %@ needed"),
    e("setup.checks.disk.low", "Setup, checks", "Only %@ free, about %@ needed"),
    e("setup.checks.continue", "Setup, checks", "Download Engine"),

    e("setup.back", "Setup, every page", "Back"),

    e("setup.engine.title", "Setup, engine", "Downloading the engine"),
    e("setup.engine.body", "Setup, engine", ""),
    e("setup.engine.progress", "Setup, engine", "%@ of %@"),
    e("setup.engine.remaining", "Setup, engine", "About %@ remaining"),
    e("setup.engine.verifying", "Setup, engine", "Checking the download"),
    e("setup.engine.unpacking", "Setup, engine", "Unpacking the engine"),
    e("setup.engine.pause", "Setup, engine", "Pause"),
    e("setup.engine.resume", "Setup, engine", "Resume"),
    e("setup.engine.cancel", "Setup, engine", "Cancel"),
    e("setup.engine.done", "Setup, engine", "Engine installed"),
    e("setup.engine.done.next", "Setup, engine", ""),
    e("setup.engine.done.continue", "Setup, engine", "Continue"),

    e("setup.engine.network.title", "Setup, engine error", "Download interrupted"),
    e("setup.engine.network.body", "Setup, engine error", "Check your internet connection and try again."),
    e("setup.engine.retry", "Setup, engine error", "Try Again"),
    e("setup.engine.disk.title", "Setup, engine error", "Not enough free space"),
    e("setup.engine.disk.body", "Setup, engine error", "The engine needs %@ of free space."),
    e("setup.engine.disk.button", "Setup, engine error", "Open Storage Settings…"),
    e("setup.engine.check.title", "Setup, engine error", "The download is damaged"),
    e("setup.engine.check.body", "Setup, engine error", "tannin deleted the damaged file."),
    e("setup.engine.check.button", "Setup, engine error", "Download Again"),
    e("setup.engine.blocked.title", "Setup, engine error", "macOS blocked part of the engine"),
    e("setup.engine.blocked.body", "Setup, engine error", "Click Open Anyway next to %@ in Privacy & Security."),
    e("setup.engine.blocked.button", "Setup, engine error", "Open Privacy & Security…"),
    e("setup.engine.blocked.retry", "Setup, engine error", "Check Again"),

    e("setup.steam.offer.title", "Setup, Steam", "Install Steam?"),
    e("setup.steam.offer.body", "Setup, Steam", "Sign in with your existing Steam account after the install."),
    e("setup.steam.offer.install", "Setup, Steam", "Install Steam"),
    e("setup.steam.offer.skip", "Setup, Steam", "Not Now"),
    e("setup.steam.offer.note", "Setup, Steam", "You can install Steam later from the sidebar."),
    e("setup.steam.installing.title", "Setup, Steam", "Installing Steam"),
    e("setup.steam.step.bottle", "Setup, Steam", "Create a bottle for Steam"),
    e("setup.steam.step.bottle.doing", "Setup, Steam", "creating a bottle for Steam"),
    e("setup.steam.step.fonts", "Setup, Steam", "Install the fonts Steam needs"),
    e("setup.steam.step.fonts.doing", "Setup, Steam", "installing the fonts Steam needs"),
    e("setup.steam.step.download", "Setup, Steam", "Download the Steam installer"),
    e("setup.steam.step.download.doing", "Setup, Steam", "downloading the Steam installer"),
    e("setup.steam.step.install", "Setup, Steam", "Run the Steam installer"),
    e("setup.steam.step.install.doing", "Setup, Steam", "running the Steam installer"),
    e("setup.steam.step.firstStart", "Setup, Steam", "Update Steam"),
    e("setup.steam.step.firstStart.doing", "Setup, Steam", "updating Steam"),
    e("setup.steam.firstStart.note", "Setup, Steam", "Steam's first update is about 235 MB and takes 15 to 25 minutes. Don't close the Steam window, even if it looks frozen."),
    e("setup.steam.elapsed", "Setup, Steam", "Running for %@"),
    e("setup.steam.restarted", "Setup, Steam", "The update is installed."),

    e("setup.steam.signIn.title", "Setup, Steam sign-in", "Sign in to Steam"),
    e("setup.steam.signIn.body", "Setup, Steam sign-in", ""),
    e("setup.steam.signIn.waiting", "Setup, Steam sign-in", "Waiting for you to sign in"),
    e("setup.steam.signIn.show", "Setup, Steam sign-in", "Show Steam Window"),
    e("setup.steam.signIn.later", "Setup, Steam sign-in", "Sign In Later"),

    e("macSteam.warning", "Setup, Steam sign-in, and Steam page", "Steam can't connect while Steam for Mac is open."),
    e("macSteam.quit", "Setup, Steam sign-in, and Steam page", "Quit Steam for Mac"),

    e("setup.steam.failed.title", "Setup, Steam error", "Couldn't install Steam"),
    e("setup.steam.failed.body", "Setup, Steam error", "Setup stopped while %@."),
    e("setup.steam.failed.network", "Setup, Steam error", "Check your internet connection and try again."),
    e("setup.steam.failed.update", "Setup, Steam error", "Steam closed before its update finished."),
    e("setup.steam.failed.other", "Setup, Steam error", ""),
    e("setup.steam.failed.retry", "Setup, Steam error", "Try Again"),
    e("setup.steam.failed.skip", "Setup, Steam error", "Skip Steam"),

    e("setup.done.title", "Setup, done", "Setup is complete"),
    e("setup.done.body", "Setup, done", "Steam games you own are in the library."),
    e("setup.done.open", "Setup, done", "Open Library"),

    e("sidebar.section.library", "Sidebar", "Library"),
    e("sidebar.section.stores", "Sidebar", "Stores"),
    e("sidebar.section.manage", "Sidebar", "Manage"),
    e("sidebar.games", "Sidebar", "Games"),
    e("sidebar.installed", "Sidebar", "Installed"),
    e("sidebar.steam", "Sidebar", "Steam"),
    e("sidebar.steam.running", "Sidebar", "Running"),
    e("sidebar.steam.off", "Sidebar", "Not running"),
    e("sidebar.steam.missing", "Sidebar", "Not installed"),
    e("sidebar.bottles", "Sidebar", "Bottles"),

    e("toolbar.addGame", "Toolbar", "Add Game…"),
    e("toolbar.search", "Toolbar", "Search games"),
    e("toolbar.activity", "Toolbar", "Show Activity"),

    e("library.title", "Games", "Games"),
    e("library.installed.title", "Games", "Installed"),
    e("library.count", "Games", "%d games"),
    e("library.count.one", "Games", "1 game"),

    e("library.empty.title", "Games, empty", "No games"),
    e("library.empty.body", "Games, empty", "Games you install in Steam appear here."),
    e("library.empty.installSteam", "Games, empty", "Install Steam"),
    e("library.empty.addProgram", "Games, empty", "Add Game…"),

    e("library.loading", "Games, loading", "Loading library"),

    e("library.error.title", "Games, error", "Can't load the library"),
    e("library.error.body", "Games, error", "Sign in to Steam and wait for any update to finish."),
    e("library.error.openSteam", "Games, error", "Open Steam"),

    e("library.search.none", "Games, search", "No results for \"%@\""),
    e("library.search.hint", "Games, search", "Check the spelling or try a new search."),
    e("library.search.add", "Games, search", "Search All Games"),

    e("library.unsupportedHidden", "Games", "%d unsupported games hidden"),
    e("library.unsupportedHidden.one", "Games", "1 unsupported game hidden"),

    e("status.works", "Status badge", "Works"),
    e("status.issues", "Status badge", "Playable"),
    e("status.fails", "Status badge", "Broken"),
    e("status.untested", "Status badge", "Untested"),
    e("status.notSupported", "Status badge", "Not supported"),

    e("cover.installed", "Cover", "Installed"),
    e("cover.notInstalled", "Cover", "Not installed"),
    e("cover.installing", "Cover", "%d%% installed"),
    e("cover.running", "Cover", "Running"),

    e("game.back", "Game page", "Games"),
    e("game.play", "Game page", "Play"),
    e("game.stop", "Game page", "Stop"),
    e("game.stop.hint", "Game page", "Save your progress in the game first."),
    e("game.install", "Game page", "Install in Steam"),
    e("game.install.hint", "Game page", "Choose an install location in Steam's install window."),
    e("game.installing", "Game page", "%@ of %@ downloaded in Steam"),
    e("game.installing.show", "Game page", "Show in Steam"),
    e("game.starting", "Game page", "Starting"),
    e("game.starting.detail", "Game page", "Restarting Steam with this game's settings"),
    e("game.running", "Game page", "Playing since %@"),
    e("game.more", "Game page", "More"),

    e("game.menu.files", "Game page, More menu", "Show Game Files in Finder"),
    e("game.menu.log", "Game page, More menu", "Show Log"),
    e("game.menu.bottle", "Game page, More menu", "Open Bottle"),
    e("game.menu.store", "Game page, More menu", "Open Store Page"),
    e("game.menu.report", "Game page, More menu", "Report a Problem"),
    e("game.menu.uninstall", "Game page, More menu", "Uninstall in Steam"),

    e("game.compat.title", "Game page", "Compatibility"),
    e("game.compat.works", "Game page", ""),
    e("game.compat.issues", "Game page", "Known problems"),
    e("game.compat.fails", "Game page", ""),
    e("game.compat.untested", "Game page", ""),
    e("game.compat.lastTest", "Game page", "Last tested %@ on %@ with tannin %@"),
    e("game.compat.report", "Game page", "Report a Result"),
    e("game.anticheat.title", "Game page", "Anti-cheat"),
    e("game.anticheat.none", "Game page", "None listed"),
    e("game.anticheat.user", "Game page", "User-level anti-cheat %@"),
    e("game.anticheat.kernel", "Game page", "Kernel-level anti-cheat %@"),
    e("game.online.title", "Game page", "Play with friends"),
    e("game.online.body", "Game page", ""),
    e("game.online.friends", "Game page", "Open Friends List"),
    e("game.online.play", "Game page", "Play with Friends"),
    e("game.online.solo", "Game page", "The friends list doesn't respond when the game starts with Play."),
    e("game.online.running", "Game page", "Invite friends from the friends list or the game's menu."),
    e("game.online.stuck", "Game page", "If the Steam window freezes, stop the game to restart Steam."),
    e("game.running.friends", "Game page", "Playing with friends since %@"),
    e("game.online.guide", "Game page", "How to Play with Friends"),
    e("game.details.title", "Game page", "Details"),
    e("game.details.store", "Game page", "Store"),
    e("game.details.size", "Game page", "Size on disk"),
    e("game.details.bottle", "Game page", "Bottle"),
    e("game.details.graphics", "Game page", "Graphics"),
    e("game.details.graphics.value", "Game page", "%@ for Direct3D %@"),

    e("game.notSupported.title", "Game page, not supported", "This game doesn't run in tannin"),
    e("game.notSupported.body", "Game page, not supported", "%@ uses the kernel-level anti-cheat %@."),
    e("game.notSupported.other", "Game page, not supported", "Other ways to play"),
    e("game.notSupported.mac", "Game page, not supported", "There's a Mac version of %@ in Steam for Mac."),
    e("game.notSupported.stream", "Game page, not supported", "%@ is available on GeForce NOW."),
    e("game.notSupported.none", "Game page, not supported", "None found"),

    e("game.fails.install", "Game page, does not run", "Install Anyway"),

    e("game.crashed.title", "Game page, error", "%@ quit unexpectedly"),
    e("game.crashed.body", "Game page, error", "The game ran for %@."),
    e("game.crashed.log", "Game page, error", "Show Log"),
    e("game.crashed.again", "Game page, error", "Play Again"),

    e("addGame.title", "Add game sheet", "Add game"),
    e("addGame.tab.list", "Add game sheet", "All Games"),
    e("addGame.tab.program", "Add game sheet", "From a File"),
    e("addGame.search", "Add game sheet", "Search all games"),
    e("addGame.search.hint", "Add game sheet", "Search for a game to see if it runs before you buy it."),
    e("addGame.row.owned", "Add game sheet", "In library"),
    e("addGame.row.store", "Add game sheet", "Open Store Page"),
    e("addGame.row.install", "Add game sheet", "Install"),
    e("addGame.row.anticheat.none", "Add game sheet", ""),
    e("addGame.row.anticheat.user", "Add game sheet", "User-level anti-cheat %@"),
    e("addGame.row.anticheat.kernel", "Add game sheet", "Kernel-level anti-cheat %@"),

    e("game.store.hint", "Game page", "Not in library"),
    e("game.store.back", "Game page", "Add Game"),

    e("addGame.program.body", "Add game sheet", "Choose the game's installer or .exe file and the bottle to run it in."),
    e("addGame.program.choose", "Add game sheet", "Choose File…"),
    e("addGame.program.drop", "Add game sheet", "Or drop an .exe or .msi file here"),
    e("addGame.program.bottle", "Add game sheet", "Bottle"),
    e("addGame.program.newBottle", "Add game sheet", "New Bottle…"),
    e("addGame.program.add", "Add game sheet", "Add"),
    e("addGame.cancel", "Add game sheet", "Cancel"),

    e("friends.title", "Play with friends sheet", "Play with friends"),
    e("friends.s1", "Play with friends sheet", "Click Open Friends List on the game page. Right-click a friend and choose Join Game, or accept their invite."),
    e("friends.s2", "Play with friends sheet", "Host a game with the Play with Friends button, then send invites."),
    e("friends.s3", "Play with friends sheet", "Use the friends list window to chat during a game."),
    e("friends.s4", "Play with friends sheet", "Friends can only connect to your game if you choose Allow when macOS asks about incoming network connections."),
    e("friends.s5", "Play with friends sheet", "Allow the microphone too if the game has voice chat."),
    e("friends.done", "Play with friends sheet", "Done"),

    e("steam.title", "Steam page", "Steam"),
    e("steam.status.running", "Steam page", "Steam is running"),
    e("steam.open.wait", "Steam page", "Stop the game to open Steam."),
    e("steam.status.off", "Steam page", "Steam isn't running"),
    e("steam.status.missing", "Steam page", "Steam isn't installed"),
    e("steam.missing.body", "Steam page", ""),
    e("steam.open", "Steam page", "Open Steam"),
    e("steam.quit", "Steam page", "Quit Steam"),
    e("steam.install", "Steam page", "Install Steam"),
    e("steam.info.version", "Steam page", "Steam version"),
    e("steam.info.tested", "Steam page", "Last tested %@"),
    e("steam.info.untested", "Steam page", "This Steam version is untested."),
    e("steam.info.bottle", "Steam page", "Bottle"),
    e("steam.info.games", "Steam page", "Games installed"),

    e("steam.broken.title", "Steam page, error", "Steam shows a black window"),
    e("steam.broken.body", "Steam page, error", ""),

    e("steam.repair", "Steam page", "Repair Steam"),
    e("steam.repairing", "Steam page", "Repairing Steam"),
    e("steam.repair.hint", "Steam page", "Reinstalls Steam in its bottle."),

    e("bottles.title", "Bottles", "Bottles"),
    e("bottles.intro", "Bottles", "A bottle is a separate Windows setup with its own programs and settings."),

    e("bottles.empty.title", "Bottles, empty", "No bottles"),
    e("bottles.empty.body", "Bottles, empty", "Install Steam to create your first bottle."),

    e("bottles.new", "Bottles", "New Bottle…"),
    e("bottles.row", "Bottles", "%d programs · %@"),
    e("bottles.row.one", "Bottles", "1 program · %@"),

    e("bottle.programs", "Bottle page", "Programs"),
    e("bottle.settings", "Bottle page", "Settings"),
    e("bottle.windows", "Bottle page", "Windows version"),
    e("bottle.graphics", "Bottle page", "Graphics"),
    e("bottle.graphics.auto", "Bottle page", "Automatic"),
    e("bottle.retina", "Bottle page", "High resolution"),
    e("bottle.retina.hint", "Bottle page", "Games use the full resolution of the Retina display."),
    e("bottle.engine", "Bottle page", "Engine"),
    e("bottle.size", "Bottle page", "Size on disk"),
    e("bottle.location", "Bottle page", "Location"),
    e("bottle.finder", "Bottle page", "Show in Finder"),
    e("bottle.run", "Bottle page", "Run Program…"),
    e("bottle.delete", "Bottle page", "Delete Bottle"),

    e("bottle.delete.title", "Delete bottle alert", "Delete the bottle \"%@\"?"),
    e("bottle.delete.body", "Delete bottle alert", "You'll lose the programs and save files in this bottle. You can't undo this action."),
    e("bottle.delete.confirm", "Delete bottle alert", "Delete"),
    e("bottle.delete.cancel", "Delete bottle alert", "Cancel"),

    e("bottle.new.title", "New bottle sheet", "New bottle"),
    e("bottle.new.name", "New bottle sheet", "Name"),
    e("bottle.new.windows", "New bottle sheet", "Windows version"),
    e("bottle.new.create", "New bottle sheet", "Create"),
    e("bottle.new.creating", "New bottle sheet", "Creating bottle"),

    e("log.title", "Log sheet", "%@ log"),
    e("log.copy", "Log sheet", "Copy Log"),
    e("log.save", "Log sheet", "Save As…"),
    e("log.report", "Log sheet", "Report a Problem"),
    e("log.report.hint", "Log sheet", "A GitHub issue opens in your browser with the log and your Mac model already filled in."),
    e("log.close", "Log sheet", "Close"),

    e("update.app.title", "Update window", "Update available"),
    e("update.app.body", "Update window", "tannin %@ is available. Install it now?"),
    e("update.app.notes", "Update window", "What's new"),
    e("update.app.install", "Update window", "Install and Relaunch"),
    e("update.app.later", "Update window", "Remind Me Later"),
    e("update.app.skip", "Update window", "Skip This Version"),
    e("update.app.auto", "Update window", "Install updates automatically"),
    e("update.app.wait", "Update window", "Stop the game to install the update."),

    e("update.engine.banner", "Engine update banner", "New engine available"),
    e("update.engine.install", "Engine update banner", "Install Now"),
    e("update.engine.installing", "Engine update banner", "Installing the new engine"),

    e("update.failed.title", "Update error", "Update failed"),
    e("update.failed.body", "Update error", "tannin couldn't verify the update."),
    e("update.failed.web", "Update error", "Open Website"),

    e("settings.general", "Settings", "General"),
    e("settings.engine", "Settings", "Engine"),
    e("settings.updates", "Settings", "Updates"),
    e("settings.advanced", "Settings", "Advanced"),

    e("settings.general.showUnsupported", "Settings, General", "Show unsupported games"),
    e("settings.general.startSteam", "Settings, General", "Start Steam when tannin opens"),
    e("settings.general.quitSteam", "Settings, General", "Quit Steam when tannin quits"),
    e("settings.general.iconFrame", "Settings, General", "Frame the icons of Windows programs"),
    e("settings.general.iconFrame.hint", "Settings, General", "Windows programs get a tannin frame in the Dock and the app switcher the next time they open."),

    e("settings.engine.installed", "Settings, Engine", "Installed engine"),
    e("settings.engine.contents", "Settings, Engine", "Wine with DXMT, DXVK, and MoltenVK"),
    e("settings.engine.redownload", "Settings, Engine", "Reinstall Engine"),
    e("settings.engine.sources", "Settings, Engine", "View Source Code"),

    e("settings.updates.auto", "Settings, Updates", "Check for tannin updates automatically"),
    e("settings.updates.data", "Settings, Updates", "Update the compatibility list every day"),
    e("settings.updates.check", "Settings, Updates", "Check Now"),
    e("settings.updates.last", "Settings, Updates", "Last checked %@"),
    e("settings.updates.list", "Settings, Updates", "Compatibility list from %@"),

    e("settings.advanced.debug", "Settings, Advanced", "Write detailed engine logs"),
    e("settings.advanced.debug.hint", "Settings, Advanced", "Logs include the engine's debug messages and use a lot of disk space."),
    e("settings.advanced.logs", "Settings, Advanced", "Show Logs in Finder"),
    e("settings.advanced.setup", "Settings, Advanced", "Run Setup Again"),

    e("menu.game", "Menu bar", "Game"),
    e("menu.checkUpdates", "Menu bar", "Check for Updates…"),

    e("about.copyright", "About window", "© 2026 Phorus Group"),

    e("ax.cover", "VoiceOver", "%@, %@, %@"),
    e("ax.badge", "VoiceOver", "Compatibility, %@"),
    e("ax.progress", "VoiceOver", "%@, %d percent"),
    e("ax.steamRow", "VoiceOver", "Steam, %@"),
    e("ax.appIcon", "VoiceOver", "tannin"),
    e("ax.stepDone", "VoiceOver", "%@, done"),
    e("ax.stepNow", "VoiceOver", "%@, in progress"),
    e("ax.stepNext", "VoiceOver", "%@, not started"),
]

let copyNotes: [String: String] = [
    "First open guide": "The steps follow Apple's support page https://support.apple.com/en-us/102445, where the warning comes back with an Open button after the password.",
    "Games, search": "The search pair is the default text of SwiftUI's `ContentUnavailableView.search`, as https://useyourloaf.com/blog/content-unavailable-views/ shows it rendered.",
]

private let copyIndex: [String: String] = Dictionary(uniqueKeysWithValues: copyCatalog.map { ($0.key, $0.text) })

func T(_ key: String, _ args: CVarArg...) -> String {
    guard let text = copyIndex[key] else { fatalError("Missing copy key \(key)") }
    return args.isEmpty ? text : String(format: text, arguments: args)
}
