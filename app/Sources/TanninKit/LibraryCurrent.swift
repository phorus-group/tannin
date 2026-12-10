import Foundation

extension LibraryIndex {
    /// The library as the app builds it, read from disk: the environments' Steam games, installed and
    /// owned, Steam for Mac's installs, Battle.net's installs, the GOG games in the environments, the
    /// programs added by hand, and with `epic` the Epic account's games, which asks legendary, and the
    /// GOG games' names and covers, which may ask GOG's database. Not-installed games are homed as the app homes them (AppState's
    /// defaultBottle: the Games environment, else the first with Steam, else the first).
    public static func current(paths: TanninPaths, epic: Bool) -> [LibraryItem] {
        let bottles = (try? BottleStore(paths: paths).list()) ?? []
        let steam = Dictionary(bottles.map { ($0.name, SteamLibrary.games(in: $0)) }, uniquingKeysWith: { a, _ in a })
        let owned = Dictionary(bottles.map { ($0.name, SteamOwnedLibrary.games(in: $0)) }, uniquingKeysWith: { a, _ in a })
        var epicOwned: [EpicStore.Game] = [], epicInstalls: [String: String] = [:]
        let store = EpicStore(paths: paths)
        if epic, store.isAuthenticated {
            epicOwned = (try? store.ownedGames()) ?? []
            epicInstalls = EpicStore.installMap((try? store.installedGames()) ?? [])
        }
        let hasSteam = { (b: Bottle) in
            FileManager.default.fileExists(atPath: b.driveC.appending(path: "Program Files (x86)/Steam/steam.exe").path)
        }
        let home = bottles.first { $0.name == "Games" } ?? bottles.first(where: hasSteam) ?? bottles.first
        let battleNet = Dictionary(bottles.map { ($0.name, BattleNetLibrary.games(in: $0)) }, uniquingKeysWith: { a, _ in a })
        // GOG as the app reads it: installs from disk, and the launch choices that decide which
        // programs added by hand its tiles stand for, so both list the same ids.
        let gogStore = GOGStore(paths: paths)
        let gogInstalled = Dictionary(bottles.map { ($0.name, GOGStore.installedGames(driveC: $0.driveC)) }, uniquingKeysWith: { a, _ in a })
        // The owned list the app saved, then installed games it doesn't hold (an offline installer's).
        var gogGames: [GOGStore.Game] = []
        if epic {
            let owned = gogStore.isAuthenticated ? GOGStore.lastSeenOwnedGames(home: paths.home) : []
            let installedOnly = Set(gogInstalled.values.joined().map(\.id)).subtracting(owned.map(\.id))
            gogGames = owned + installedOnly.sorted().compactMap { gogStore.game($0) }
        }
        return LibraryIndex.build(bottles: bottles, steamByBottle: steam, steamOwnedByBottle: owned,
                                  macInstalled: MacSteam.installedGames(), epicOwned: epicOwned, epicInstalls: epicInstalls,
                                  gogGames: gogGames, gogInstalledByBottle: gogInstalled,
                                  gogLaunchChoice: GOGSettings.load(gogStore).launchChoice,
                                  battleNetByBottle: battleNet,
                                  plays: LibraryStore(paths: paths).load(), defaultBottle: home?.name,
                                  pinExists: { b, pin in FileManager.default.fileExists(atPath: pin.executableURL(driveC: b.driveC).path) })
    }

    public static let steamBottleName = "Steam"

    public static func appPlays(_ item: LibraryItem) -> Bool {
        item.steamAppID == nil || (item.bottleName == steamBottleName && item.installed)
    }

    public static func appPlaysSteam(appid: Int, bottles: [Bottle]) -> Bool {
        guard let steam = bottles.first(where: { $0.settings.name == steamBottleName }) else { return false }
        return SteamLibrary.games(in: steam).contains { $0.appid == appid && $0.isFullyInstalled }
    }
}
