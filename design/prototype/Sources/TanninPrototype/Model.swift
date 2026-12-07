import SwiftUI

enum Compat {
    case works, issues, fails, untested, notSupported

    var label: String {
        switch self {
        case .works: T("status.works")
        case .issues: T("status.issues")
        case .fails: T("status.fails")
        case .untested: T("status.untested")
        case .notSupported: T("status.notSupported")
        }
    }

    var symbol: String {
        switch self {
        case .works: "checkmark.circle.fill"
        case .issues: "exclamationmark.circle.fill"
        case .fails: "xmark.circle.fill"
        case .untested: "questionmark.circle.fill"
        case .notSupported: "nosign"
        }
    }

    var tint: Color {
        switch self {
        case .works: Palette.statusWorks.color
        case .issues: Palette.statusIssues.color
        case .fails, .notSupported: Palette.statusFails.color
        case .untested: Palette.statusUntested.color
        }
    }
}

enum AntiCheat {
    case none
    case user(String)
    case kernel(String)
}

enum InstallState: Equatable {
    case notInstalled, installing(Int), installed, running
}

struct Game: Identifiable {
    let id: String
    let name: String
    let appID: String
    let compat: Compat
    let antiCheat: AntiCheat
    var install: InstallState
    let sizeGB: String
    let direct3D: String
    let layer: String
    let issues: [String]
    let failText: String?
    let macVersion: Bool
    let geforceNow: Bool
    let hue: Double
}

enum Sample {
    static let testDate = "2026-12-05"
    static let testMac = "MacBook Pro M2 Pro, macOS 27.0.1"
    static let version = "2026.12.1"
    static let newVersion = "2026.12.2"

    static let games: [Game] = [
        Game(id: "lantern", name: "Lantern Rift", appID: "1000010", compat: .works, antiCheat: .none, install: .installed, sizeGB: "12.4 GB", direct3D: "11", layer: "DXMT", issues: [], failText: nil, macVersion: false, geforceNow: false, hue: 0.02),
        Game(id: "harbor", name: "Harbor Kitchen", appID: "1000020", compat: .works, antiCheat: .none, install: .installed, sizeGB: "3.1 GB", direct3D: "11", layer: "DXMT", issues: [], failText: nil, macVersion: false, geforceNow: false, hue: 0.55),
        Game(id: "tidepool", name: "Tidepool Tactics", appID: "1000030", compat: .issues, antiCheat: .none, install: .notInstalled, sizeGB: "8.7 GB", direct3D: "12", layer: "vkd3d-proton", issues: ["Cut scenes stop for a second when they start.", "Controller vibration does not work."], failText: nil, macVersion: false, geforceNow: false, hue: 0.42),
        Game(id: "courier", name: "Night Courier", appID: "1000040", compat: .untested, antiCheat: .none, install: .notInstalled, sizeGB: "21 GB", direct3D: "11", layer: "DXMT", issues: [], failText: nil, macVersion: false, geforceNow: false, hue: 0.66),
        Game(id: "cs2", name: "Counter-Strike 2", appID: "730", compat: .untested, antiCheat: .user("Valve Anti-Cheat"), install: .notInstalled, sizeGB: "33 GB", direct3D: "11", layer: "DXMT", issues: [], failText: nil, macVersion: false, geforceNow: true, hue: 0.08),
        Game(id: "moss", name: "Moss and Iron", appID: "1000060", compat: .fails, antiCheat: .none, install: .notInstalled, sizeGB: "45 GB", direct3D: "12", layer: "vkd3d-proton", issues: [], failText: "The game stops on a black screen after the logo. The log ends with a Direct3D 12 feature the engine does not have yet.", macVersion: false, geforceNow: false, hue: 0.3),
        Game(id: "peaks", name: "Quiet Peaks", appID: "1000090", compat: .works, antiCheat: .none, install: .notInstalled, sizeGB: "2.2 GB", direct3D: "9", layer: "DXVK", issues: [], failText: nil, macVersion: false, geforceNow: false, hue: 0.75),
        Game(id: "rust", name: "Rust", appID: "252490", compat: .notSupported, antiCheat: .kernel("Easy Anti-Cheat"), install: .notInstalled, sizeGB: "", direct3D: "11", layer: "", issues: [], failText: nil, macVersion: true, geforceNow: true, hue: 0.05),
        Game(id: "helldivers", name: "HELLDIVERS 2", appID: "553850", compat: .notSupported, antiCheat: .kernel("Easy Anti-Cheat"), install: .notInstalled, sizeGB: "", direct3D: "12", layer: "", issues: [], failText: nil, macVersion: false, geforceNow: false, hue: 0.13),
    ]

    static func game(_ id: String) -> Game { games.first { $0.id == id }! }

    struct Bottle: Identifiable {
        let id: String
        let name: String
        let programs: [String]
        let size: String
        let windows: String
    }

    static let bottles: [Bottle] = [
        Bottle(id: "steam", name: "Steam", programs: ["Steam", "Lantern Rift", "Harbor Kitchen"], size: "19.6 GB", windows: "Windows 10"),
        Bottle(id: "tools", name: "Map editor", programs: ["Tidepool map editor"], size: "640 MB", windows: "Windows 10"),
    ]

    static let logLines = """
    2026-12-07 20:14:02 tannin 2026.12.1, engine 2026.12.1, macOS 27.0.1, Apple M2 Pro
    2026-12-07 20:14:02 bottle Steam, Windows 10, game list entry 1000010 graphics=dxmt sync=msync
    2026-12-07 20:14:03 restarting wineserver for the game, WINEMSYNC=1
    2026-12-07 20:14:05 steam.exe -silent -applaunch 1000010
    2026-12-07 20:14:19 LanternRift.exe started, pid 0124
    2026-12-07 20:51:40 err:seh:NtRaiseException Unhandled exception code c0000005 flags 0 addr 0x14012af30
    2026-12-07 20:51:40 LanternRift.exe exited with code 3221225477
    """
}
