import XCTest
@testable import TanninKit
@testable import TanninApp

final class MenuBarAndMacAppsTests: XCTestCase {
    private var root: URL!

    override func setUp() {
        root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/tannin-menubar-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: root) }

    private func game(_ appid: Int, _ name: String, flags: Int? = 4, played: TimeInterval? = nil, compat: Compat = .works) -> LibraryGame {
        let installed = flags.map {
            SteamGame(appid: appid, name: name, installdir: name, sizeOnDisk: 1, stateFlags: $0,
                      lastPlayed: played.map { Date(timeIntervalSince1970: $0) }, libraryRoot: root.appending(path: "steam"))
        }
        return LibraryGame(appid: appid, name: name, compat: compat, antiCheat: nil, kernelAntiCheat: false,
                           installed: installed, art: nil, renderer: nil)
    }

    @MainActor
    private func model() -> AppModel {
        let model = AppModel(paths: TanninPaths(home: root), startServices: false)
        model.games = [
            game(1, "testgame b", played: 100),
            game(2, "testgame a", played: 300),
            game(3, "testgame c"),
            game(4, "testgame d", flags: nil, played: 400),
            game(5, "testgame e", flags: 1026, played: 500),
            game(6, "testgame f", played: 200),
            game(7, "testgame g", played: 600, compat: .notSupported),
            game(8, "testgame h", played: 50),
        ]
        return model
    }

    @MainActor
    func testTheMenuBarListsRecentAndInstalledGamesThatCanStart() {
        let model = model()
        XCTAssertEqual(model.menuBarRecent.map(\.appid), [2, 6, 1])
        XCTAssertEqual(model.menuBarInstalled.map(\.appid), [2, 1, 3, 6, 8])
    }

    @MainActor
    func testAPlayLinkPlaysAnInstalledGameAndOtherwiseShowsItsPage() {
        let model = model()
        let token = PlayLink.token(in: model.paths)
        XCTAssertEqual(model.linkAction(PlayLink.url(for: .steam(appid: 2), token: token)), .play(2))
        XCTAssertEqual(model.linkAction(PlayLink.url(for: .steam(appid: 2), token: "other")), .showGame(2))
        XCTAssertEqual(model.linkAction(PlayLink.url(for: .steam(appid: 4), token: token)), .showGame(4))
        XCTAssertEqual(model.linkAction(PlayLink.url(for: .launcher(id: "steam"), token: token)), .openSteam)
        XCTAssertNil(model.linkAction(PlayLink.url(for: .steam(appid: 99), token: token)))
        XCTAssertEqual(model.linkAction(PlayLink.url(for: .gog(id: "1"), token: token)), .launch(.gog(id: "1")))
        XCTAssertEqual(model.linkAction(PlayLink.url(for: .gog(id: "1"), token: "other")), .showWindow)
    }

    @MainActor
    func testApplicationsGetAnAppForEachInstalledGameAndStoreTheSwitchesAllow() throws {
        let model = model()
        let steamExe = root.appending(path: "Steam/drive_c/Program Files (x86)/Steam/steam.exe")
        let defaults = UserDefaults(suiteName: "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-macapps-\(UUID().uuidString)")!
        XCTAssertEqual(model.macAppEntries(defaults: defaults, steamExe: steamExe).map(\.libraryID),
                       ["launcher:steam", "steam:1", "steam:2", "steam:3", "steam:6", "steam:8"])
        defaults.set(false, forKey: AppSettings.macAppsShownKey)
        XCTAssertEqual(model.macAppEntries(defaults: defaults, steamExe: steamExe).map(\.libraryID), [])
        model.setMacApp("steam:3", shown: true, defaults: defaults)
        XCTAssertEqual(model.macAppEntries(defaults: defaults, steamExe: steamExe).map(\.libraryID), ["steam:3"])
        defaults.set(true, forKey: AppSettings.macAppsShownKey)
        model.setMacApp("launcher:steam", shown: false, defaults: defaults)
        XCTAssertEqual(model.macAppEntries(defaults: defaults, steamExe: steamExe).map(\.libraryID),
                       ["steam:1", "steam:2", "steam:3", "steam:6", "steam:8"])
        XCTAssertEqual(model.macAppEntries(defaults: defaults, steamExe: nil).first?.libraryID, "steam:1")

        let entry = try XCTUnwrap(model.macAppEntries(defaults: defaults, steamExe: steamExe).first)
        XCTAssertEqual(entry.title, "testgame b")
        XCTAssertEqual(entry.link, PlayLink.url(for: .steam(appid: 1), token: PlayLink.token(in: model.paths)))
    }
}
