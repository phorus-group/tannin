import SwiftUI

struct Shot {
    let id: String
    let flow: String
    let title: String
    let size: CGSize
    let view: () -> AnyView
}

private let main = Size.windowDefault
private let setup = Size.setupWindow

private func s(_ id: String, _ flow: String, _ title: String, _ size: CGSize, _ v: @escaping () -> some View) -> Shot {
    Shot(id: id, flow: flow, title: title, size: size, view: { AnyView(v()) })
}

let shots: [Shot] = [
    s("install.diskImage", "First install", "Disk image window", CGSize(width: 640, height: 460)) { DiskImageWindow() },
    s("install.openAnyway", "First install", "First open guide, shown on the website and in the README", CGSize(width: 640, height: 600)) { OpenAnywayGuide() },

    s("setup.welcome", "First start", "Welcome", setup) { SetupWelcome() },
    s("setup.checks.ok", "First start", "Checks passed", setup) { SetupChecks(rosetta: true, diskOK: true) },
    s("setup.checks.rosetta", "First start", "Rosetta missing", setup) { SetupChecks(rosetta: false, diskOK: true) },
    s("setup.checks.disk", "First start", "Not enough space", setup) { SetupChecks(rosetta: true, diskOK: false) },
    s("setup.engine.downloading", "First start", "Engine download running", setup) { SetupEngine(state: .downloading) },
    s("setup.engine.paused", "First start", "Engine download paused", setup) { SetupEngine(state: .paused) },
    s("setup.engine.verifying", "First start", "Engine download checked", setup) { SetupEngine(state: .verifying) },
    s("setup.engine.done", "First start", "Engine ready", setup) { SetupEngine(state: .done) },
    s("setup.engine.network", "First start", "Engine download, connection lost", setup) { SetupEngine(state: .network) },
    s("setup.engine.disk", "First start", "Engine download, disk full", setup) { SetupEngine(state: .disk) },
    s("setup.engine.checksum", "First start", "Engine download damaged", setup) { SetupEngine(state: .checksum) },
    s("setup.engine.blocked", "First start", "Engine part stopped by macOS", setup) { SetupEngine(state: .blocked) },

    s("setup.steam.offer", "Steam install and sign-in", "Offer to install Steam", setup) { SetupSteamOffer() },
    s("setup.steam.installing", "Steam install and sign-in", "Steam installing, first start", setup) { SetupSteamInstall(state: .installing) },
    s("setup.steam.restarted", "Steam install and sign-in", "Steam restarted after its update", setup) { SetupSteamInstall(state: .restarted) },
    s("setup.steam.failed", "Steam install and sign-in", "Steam install failed", setup) { SetupSteamInstall(state: .failed) },
    s("setup.steam.signIn", "Steam install and sign-in", "Waiting for sign-in", setup) { SetupSteamSignIn(macSteamOpen: false) },
    s("setup.steam.signIn.macSteam", "Steam install and sign-in", "Mac Steam app is open", setup) { SetupSteamSignIn(macSteamOpen: true) },
    s("setup.done", "Steam install and sign-in", "Setup done", setup) { SetupDone() },

    s("library.empty", "Adding and starting a game", "Games, empty", main) { LibraryScreen(state: .empty) },
    s("library.loading", "Adding and starting a game", "Games, loading", main) { LibraryScreen(state: .loading) },
    s("library.loaded", "Adding and starting a game", "Games", main) { LibraryScreen(state: .loaded) },
    s("library.installed", "Adding and starting a game", "Installed games", main) { LibraryScreen(state: .installed) },
    s("library.error", "Adding and starting a game", "Games, Steam library cannot be read", main) { LibraryScreen(state: .error) },
    s("library.noResults", "Adding and starting a game", "Games, search without result", main) { LibraryScreen(state: .noResults) },
    s("addGame.list", "Adding and starting a game", "Add game, from the game list", main) { AddGameSheet(program: false) },
    s("addGame.game", "Adding and starting a game", "Game page of a game not owned, opened from Add game", main) { GameScreen(game: Sample.game("cs2"), state: .untested, owned: false) },
    s("addGame.program", "Adding and starting a game", "Add game, Windows program", main) { AddGameSheet(program: true) },
    s("game.notInstalled", "Adding and starting a game", "Game page, runs, not installed", main) { GameScreen(game: Sample.game("peaks"), state: .notInstalled) },
    s("game.installing", "Adding and starting a game", "Game page, installing in Steam", main) { GameScreen(game: Sample.game("peaks"), state: .installing) },
    s("game.ready", "Adding and starting a game", "Game page, ready to play", main) { GameScreen(game: Sample.game("lantern"), state: .ready) },
    s("game.starting", "Adding and starting a game", "Game page, starting", main) { GameScreen(game: Sample.game("lantern"), state: .starting) },
    s("game.running", "Adding and starting a game", "Game page, playing", main) { GameScreen(game: Sample.game("lantern"), state: .running) },
    s("game.issues", "Adding and starting a game", "Game page, runs with problems", main) { GameScreen(game: Sample.game("tidepool"), state: .issues) },
    s("game.untested", "Adding and starting a game", "Game page, not tested", main) { GameScreen(game: Sample.game("cs2"), state: .untested) },

    s("game.notSupported.other", "A game that cannot run", "Kernel-level anti-cheat, other ways known", main) { GameScreen(game: Sample.game("rust"), state: .notSupported) },
    s("game.notSupported.none", "A game that cannot run", "Kernel-level anti-cheat, no other way known", main) { GameScreen(game: Sample.game("helldivers"), state: .notSupported) },
    s("game.fails", "A game that cannot run", "Did not run in the last test", main) { GameScreen(game: Sample.game("moss"), state: .fails) },

    s("game.online", "Joining a friend", "Game page, play with friends card", main) { GameScreen(game: Sample.game("lantern"), state: .ready) },
    s("game.withFriends", "Joining a friend", "Game page, playing with friends", main) { GameScreen(game: Sample.game("lantern"), state: .runningWithFriends) },
    s("friends.sheet", "Joining a friend", "How joining works", main) { FriendsSheet() },

    s("update.app", "Update", "New Tannin version", CGSize(width: 560, height: 420)) { UpdateWindow(state: .available) },
    s("update.app.wait", "Update", "New version while a game runs", CGSize(width: 560, height: 480)) { UpdateWindow(state: .waitingForGame) },
    s("update.app.failed", "Update", "Update signature check failed", CGSize(width: 560, height: 220)) { UpdateWindow(state: .failed) },
    s("update.engine", "Update", "New engine banner", main) { EngineUpdateBanner(installing: false) },
    s("update.engine.installing", "Update", "Engine installing", main) { EngineUpdateBanner(installing: true) },

    s("game.crashed", "Error with its log", "Game page, game closed", main) { GameScreen(game: Sample.game("lantern"), state: .crashed) },
    s("log.sheet", "Error with its log", "Log sheet", main) { LogSheet() },

    s("steam.running", "Steam", "Steam running", main) { SteamScreen(state: .running) },
    s("steam.off", "Steam", "Steam not running", main) { SteamScreen(state: .off) },
    s("steam.missing", "Steam", "Steam not installed", main) { SteamScreen(state: .missing) },
    s("steam.broken", "Steam", "Steam window black", main) { SteamScreen(state: .broken) },
    s("steam.repairing", "Steam", "Repairing Steam", main) { SteamScreen(state: .repairing) },
    s("steam.untestedVersion", "Steam", "Steam version not tested yet", main) { SteamScreen(state: .untestedVersion) },
    s("steam.macSteam", "Steam", "Mac Steam app open", main) { SteamScreen(state: .macSteam) },

    s("bottles.list", "Managing bottles", "Bottles", main) { BottlesScreen(state: .list) },
    s("bottles.empty", "Managing bottles", "Bottles, empty", main) { BottlesScreen(state: .empty) },
    s("bottle.detail", "Managing bottles", "Bottle page", main) { BottleDetail() },
    s("bottle.new", "Managing bottles", "New bottle", main) { NewBottleSheet(creating: false) },
    s("bottle.creating", "Managing bottles", "New bottle, being made", main) { NewBottleSheet(creating: true) },
    s("bottle.deleteConfirm", "Managing bottles", "Delete bottle alert", main) { DeleteBottleAlert() },

    s("settings.general", "Settings", "General", CGSize(width: 560, height: 360)) { SettingsWindow(pane: .general) },
    s("settings.engine", "Settings", "Engine", CGSize(width: 560, height: 360)) { SettingsWindow(pane: .engine) },
    s("settings.updates", "Settings", "Updates", CGSize(width: 560, height: 360)) { SettingsWindow(pane: .updates) },
    s("settings.advanced", "Settings", "Advanced", CGSize(width: 560, height: 360)) { SettingsWindow(pane: .advanced) },

    s("icon", "App icon", "App icon concept", CGSize(width: 560, height: 300)) {
        HStack(spacing: Space.xxl) { AppIcon(size: 256); VStack(spacing: Space.l) { AppIcon(size: 64); AppIcon(size: 32); AppIcon(size: 16) } }
            .frame(maxWidth: .infinity, maxHeight: .infinity).background(Palette.surface.color)
    },
]

let shotIndex: [String: Shot] = Dictionary(uniqueKeysWithValues: shots.map { ($0.id, $0) })
