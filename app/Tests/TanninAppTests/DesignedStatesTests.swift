import XCTest
@testable import TanninKit
@testable import TanninApp

final class GameCrashedTests: XCTestCase {
    @MainActor
    func testAGameThatNeverAppearsAfterPlayShowsAsCrashed() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        model.startingGame = 620
        model.startingSince = Date().addingTimeInterval(-200)
        await model.refreshProcesses()
        XCTAssertNil(model.startingGame)
        XCTAssertEqual(model.crashedGame, CrashedGame(appid: 620, ranFor: 0))
    }

    @MainActor
    func testAGameThatQuitsSecondsAfterItStartedShowsAsCrashedWithItsPlayTime() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let game = try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        home.stop(game)
        await model.refreshProcesses()
        XCTAssertEqual(model.crashedGame?.appid, 620)
        XCTAssertLessThan(model.crashedGame?.ranFor ?? 99, 30)
    }
}

final class SetupResumeTests: XCTestCase {
    @MainActor
    func testSetupContinuesAtTheSteamStepAfterAQuitDuringTheSteamInstall() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try FileManager.default.removeItem(at: home.bottle.url)
        let suite = "tannin-setup-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = home.model()
        first.setupDefaults = defaults
        first.setupPage = .steamInstalling
        let next = home.model()
        next.setupDefaults = defaults
        XCTAssertEqual(next.resumePage(), .steamOffer)
        next.engine = nil
        defaults.set(SetupPage.engine.rawValue, forKey: AppModel.setupPageKey)
        XCTAssertEqual(next.resumePage(), .checks)
    }
}

final class EngineBlockedPageTests: XCTestCase {
    @MainActor
    func testSetupNamesTheEngineFileMacOSBlocks() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let engine = try home.installEngine("x64-r23")
        let library = engine.root.appending(path: "engine/lib/wine/x86_64-unix/winemetal.so")
        try Data().write(to: library)
        let value = Data("0081;00000000;Safari;".utf8)
        _ = value.withUnsafeBytes { setxattr(library.path, "com.apple.quarantine", $0.baseAddress, value.count, 0, 0) }
        let model = home.model()
        model.checkEngineBlocked(engine)
        XCTAssertEqual(model.enginePhase, .blocked("winemetal.so"))
        removexattr(library.path, "com.apple.quarantine", 0)
        model.checkEngineBlocked(engine)
        XCTAssertEqual(model.enginePhase, .done)
    }
}

final class SteamBrokenStateTests: XCTestCase {
    @MainActor
    func testTheSteamPageShowsABrokenSteamFromItsLog() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let steam = try home.startSteam()
        try await Task.sleep(for: .milliseconds(200))
        let model = home.model()
        await model.refreshProcesses()
        XCTAssertTrue(model.steamRunning)
        XCTAssertFalse(model.steamBroken)
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"; f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = .current
        try FileManager.default.createDirectory(at: home.steamRoot.appending(path: "logs"), withIntermediateDirectories: true)
        try "[\(f.string(from: Date().addingTimeInterval(2)))] killing unresponsive browser\r\n"
            .write(to: home.steamRoot.appending(path: "logs/webhelper.txt"), atomically: true, encoding: .utf8)
        await model.refreshProcesses()
        XCTAssertTrue(model.steamBroken)
        home.stop(steam)
        await model.refreshProcesses()
        XCTAssertFalse(model.steamBroken)
    }
}
