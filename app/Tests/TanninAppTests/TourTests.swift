import XCTest
@testable import TanninKit
@testable import TanninApp

final class TourTests: XCTestCase {
    private var root: URL!

    override func setUp() {
        root = FileManager.default.temporaryDirectory.appending(path: "tannin-tour-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: root) }

    @MainActor
    private func model(installed: Bool) -> AppModel {
        let model = AppModel(paths: TanninPaths(home: root), startServices: false)
        let steam = root.appending(path: "steam")
        model.games = [("testgame b", 20), ("testgame a", 10)].map { name, appid in
            LibraryGame(appid: appid, name: name, compat: .works, antiCheat: nil, kernelAntiCheat: false,
                        installed: installed ? SteamGame(appid: appid, name: name, installdir: name, sizeOnDisk: 1, stateFlags: 4,
                                                         lastPlayed: nil, libraryRoot: steam) : nil,
                        art: nil, renderer: nil)
        }
        return model
    }

    @MainActor
    func testEachStepShowsThePageOrSettingsPaneOfItsControl() {
        let defaults = UserDefaults(suiteName: "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-tour-\(UUID().uuidString)")!
        let model = model(installed: true)
        model.page = .bottles
        model.settingsTab = .advanced
        model.startTour()
        var shown: [String] = []
        repeat {
            shown.append("\(model.tour!.current) \(model.page) \(model.tourInSettings ? "\(model.settingsTab)" : "-")")
            model.tourNext(defaults: defaults)
        } while model.tour != nil
        XCTAssertEqual(shown, [
            "library games -",
            "addGame games -",
            "play game(10) -",
            "steam steam -",
            "bottles bottles -",
            "menuBar bottles general",
            "macApps bottles general",
        ])
        XCTAssertEqual(model.page, .games)
        XCTAssertTrue(defaults.bool(forKey: GuidedTour.shownKey))
    }

    @MainActor
    func testBackLeavesSettingsAndSkipEndsTheTourForGood() {
        let defaults = UserDefaults(suiteName: "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-tour-\(UUID().uuidString)")!
        let model = model(installed: false)
        model.startTour()
        XCTAssertEqual(model.tour?.stops.contains(.play), false)
        for _ in 0..<4 { model.tourNext(defaults: defaults) }
        XCTAssertEqual(model.tour?.current, .menuBar)
        XCTAssertTrue(model.tourInSettings)
        model.tourBack()
        XCTAssertEqual(model.tour?.current, .bottles)
        XCTAssertFalse(model.tourInSettings)
        model.endTour(defaults: defaults)
        XCTAssertNil(model.tour)
        XCTAssertEqual(model.page, .games)
        XCTAssertTrue(defaults.bool(forKey: GuidedTour.shownKey))
        model.startTour()
        XCTAssertEqual(model.tour?.current, .library)
    }
}
