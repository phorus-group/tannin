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
    func testSetupContinuesAtTheStepItReached() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-setup-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = home.model()
        first.setupDefaults = defaults
        func next(_ engine: Bool = true) -> AppModel {
            let model = home.model()
            model.setupDefaults = defaults
            if !engine { model.engine = nil }
            return model
        }
        first.setupPage = .steamInstalling
        XCTAssertEqual(next().resumePage(), .steamInstalling)
        first.steamFailedStep = .download
        first.setupPage = .steamFailed
        let failed = next()
        XCTAssertEqual(failed.resumePage(), .steamFailed)
        failed.resumeSetup(at: .steamFailed)
        XCTAssertEqual(failed.steamFailedStep, .download)
        first.setupPage = .engine
        XCTAssertEqual(next(false).resumePage(), .engine)
        XCTAssertEqual(next().resumePage(), .engine)
        first.setupPage = .signIn
        XCTAssertEqual(next().resumePage(), .signIn)
    }

    @MainActor
    func testAResumedEngineStepChecksTheEngineMacOSBlocked() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let engine = try home.installEngine("x64-r23")
        let library = engine.root.appending(path: "engine/lib/wine/x86_64-unix/winemetal.so")
        try Data().write(to: library)
        let value = Data("0081;00000000;Safari;".utf8)
        _ = value.withUnsafeBytes { setxattr(library.path, "com.apple.quarantine", $0.baseAddress, value.count, 0, 0) }
        let model = home.model()
        let manifest = home.root.appending(path: "bundled.json")
        try JSONEncoder().encode(engine.manifest).write(to: manifest)
        model.bundledManifestURL = manifest
        model.resumeSetup(at: .engine)
        XCTAssertEqual(model.setupPage, .engine)
        XCTAssertEqual(model.enginePhase, .blocked("winemetal.so"))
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

final class StopAndLogTests: XCTestCase {
    @MainActor
    func testStoppingAGameIsNotACrash() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let game = try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        model.stop(try XCTUnwrap(model.game(620)))
        home.stop(game)
        await model.refreshProcesses()
        XCTAssertNil(model.crashedGame)
    }

    @MainActor
    func testShowLogOpensTheLogOfThatGamesLastRun() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try FileManager.default.createDirectory(at: home.paths.logs, withIntermediateDirectories: true)
        let first = home.paths.logs.appending(path: "1-Steam-steam.exe.log"), second = home.paths.logs.appending(path: "2-Steam-steam.exe.log")
        try "testgame one".write(to: first, atomically: true, encoding: .utf8)
        try "testgame two".write(to: second, atomically: true, encoding: .utf8)
        let model = home.model()
        model.gameLogs[10] = first
        model.openGameLog(10, title: "testgame")
        XCTAssertEqual(model.logText, "testgame one")
        model.openGameLog(20, title: "testgame")
        XCTAssertEqual(model.logText, "")
    }
}

final class StopCalibratingEarlyTests: XCTestCase {
    @MainActor
    func testAStopBeforeTheFirstStateFileReachesTheGameOnceTheFileAppears() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-stop-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        MetalFXUpscaling.startCalibration("steam:620", screen: GameScreen(size: PixelSize(3456, 2234), refreshRate: 120), context: .init(engine: "", gpu: ""), defaults: defaults)
        try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        model.stopCalibratingUpscaling(.steam(620), defaults: defaults)
        let folder = MetalFXUpscaling.folder(bottle: home.bottle.url, game: .steam(620))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try "phase start\npaused 0\n".write(to: folder.appending(path: "game.exe.state"), atomically: true, encoding: .utf8)
        await model.refreshProcesses()
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appending(path: "game.exe.stop").path))
    }
}

final class LogOfThisStartTests: XCTestCase {
    @MainActor
    func testShowLogDuringAFailedStartOpensTheLogOfThatStartAndNotTheLastOne() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        try FileManager.default.createDirectory(at: home.paths.logs, withIntermediateDirectories: true)
        let old = home.paths.logs.appending(path: "1-Steam-steam.exe.log")
        try "testgame earlier".write(to: old, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-600)], ofItemAtPath: old.path)
        let model = home.model()
        model.reloadLibrary()
        model.gameLogs[620] = old
        let game = try XCTUnwrap(model.game(620))
        let start = model.play(game, withFriends: false)
        XCTAssertNil(model.gameLogs[620], "the last start's log is not this start's")
        await start?.value
        model.openGameLog(620, title: "testgame")
        XCTAssertTrue(model.logText.hasPrefix("# tannin testengine bottle=Steam"), "the log this start opened: \(model.logText)")
        XCTAssertFalse(model.logText.contains("testgame earlier"))
    }
}
