import XCTest
@testable import TanninKit
@testable import TanninApp

final class EngineChoiceTests: XCTestCase {
    @MainActor
    func testTheAppUsesTheNewestCompleteEngineByRevisionNumber() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        for id in ["x64-r9", "x64-r13", "x64-r23"] { try home.installEngine(id) }
        let model = home.model()
        model.chooseEngine()
        XCTAssertEqual(model.engine?.id, "x64-r23")
    }
}

final class EngineMoveTests: XCTestCase {
    @MainActor
    func testANewerEngineTakesTheBottlesOnlyWhenNoGameOfTheBottleRuns() async throws {
        let home = try TestSteamHome(engineID: "x64-r13")
        defer { home.tearDown() }
        try home.installEngine("x64-r13")
        try home.installEngine("x64-r23")
        try home.install(appid: 620)
        let model = home.model()
        model.chooseEngine()
        model.reloadLibrary()
        let game = try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        await model.moveBottlesToEngine()
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, "x64-r13")
        home.stop(game)
        await model.refreshProcesses()
        await model.moveBottlesToEngine()
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, "x64-r23")
        let backups = home.paths.home.appending(path: "tannin-backups")
        let folder = try XCTUnwrap(FileManager.default.contentsOfDirectory(atPath: backups.path).first)
        XCTAssertTrue(folder.hasSuffix("-before-engine-x64-r23"))
        XCTAssertEqual(try Bottle.load(backups.appending(path: "\(folder)/Steam")).settings.engineID, "x64-r13")
    }

    @MainActor
    func testABottleThatCouldNotBeCopiedIsNamedAndTriedAgainOnlyAtTheNextStart() async throws {
        let home = try TestSteamHome(engineID: "x64-r13")
        let locked = home.bottle.driveC.appending(path: "users/testuser/AppData/Roaming/testgame/zz-locked.dat")
        defer { chmod(locked.path, 0o644); home.tearDown() }
        try home.installEngine("x64-r13")
        try home.installEngine("x64-r23")
        try FileManager.default.createDirectory(at: locked.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("testdata".utf8).write(to: locked)
        chmod(locked.path, 0)
        let model = home.model()
        model.chooseEngine()
        await model.moveBottlesToEngine()
        let reason = try XCTUnwrap(model.unmovedBottles["Steam"])
        XCTAssertFalse(reason.isEmpty)
        XCTAssertTrue(T("update.bottle.notMoved.body", reason).contains(reason))
        let kept = FileManager.default.enumerator(atPath: home.paths.home.appending(path: "tannin-backups").path)?.allObjects ?? []
        XCTAssertTrue(kept.isEmpty, "\(kept)")
        chmod(locked.path, 0o644)
        await model.moveBottlesToEngine()
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, "x64-r13", "not again while the app runs")
        let next = home.model()
        next.chooseEngine()
        await next.moveBottlesToEngine()
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, "x64-r23")
        XCTAssertTrue(next.unmovedBottles.isEmpty)
    }

    @MainActor
    func testANewerBundledEngineShowsTheBanner() throws {
        let home = try TestSteamHome(engineID: "x64-r13")
        defer { home.tearDown() }
        try home.installEngine("x64-r13")
        let manifest = home.root.appending(path: "bundled.json")
        try JSONEncoder().encode(EngineManifest(id: "x64-r23", displayName: "x64-r23", arch: "x86_64", minMacOS: "14.0", components: [:]))
            .write(to: manifest)
        let model = home.model()
        model.bundledManifestURL = manifest
        model.chooseEngine()
        model.checkEngineUpdate()
        XCTAssertEqual(model.engineUpdate, .available)
    }

    @MainActor
    func testABottleWithAGameFromAnEarlierSessionDoesNotMoveAtStart() async throws {
        let home = try TestSteamHome(engineID: "x64-r13")
        defer { home.tearDown() }
        try home.installEngine("x64-r13")
        try home.installEngine("x64-r23")
        try home.install(appid: 620)
        try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        let model = home.model()
        model.chooseEngine()
        await model.moveBottlesToEngine()
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, "x64-r13")
    }

    @MainActor
    func testANewEngineMacOSBlocksIsNotUsedAndTheBannerSaysSo() async throws {
        let home = try TestSteamHome(engineID: "x64-r13")
        defer { home.tearDown() }
        try home.installEngine("x64-r13")
        let fresh = try home.installEngine("x64-r23")
        let library = fresh.root.appending(path: "engine/lib/wine/x86_64-unix/winemetal.so")
        try Data().write(to: library)
        let value = Data("0081;00000000;Safari;".utf8)
        _ = value.withUnsafeBytes { setxattr(library.path, "com.apple.quarantine", $0.baseAddress, value.count, 0, 0) }
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-blocked-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = home.model()
        model.setupDefaults = defaults
        model.engine = try XCTUnwrap(EngineStore(paths: home.paths).installedEngines().first { $0.id == "x64-r13" })
        await model.finishEngineUpdate(fresh)
        XCTAssertEqual(model.engineUpdate, .blocked("winemetal.so"))
        XCTAssertEqual(model.engine?.id, "x64-r13")
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, "x64-r13")
    }
}

final class EngineMoveLaunchTests: XCTestCase {
    @MainActor
    func testNothingStartsInABottleThatIsMoving() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        model.movingBottles = [AppModel.steamBottleName]
        let file = home.bottle.driveC.appending(path: "setup.exe")
        try Data().write(to: file)
        XCTAssertNil(model.run(file, in: home.bottle))
        XCTAssertNil(model.steamURL("steam://open/main"))
        XCTAssertNil(model.startSteamWindow())
    }
}

final class EngineRestartTests: XCTestCase {
    @MainActor
    private func setup() throws -> (TestSteamHome, AppModel, UserDefaults, String) {
        let home = try TestSteamHome(engineID: "x64-r13")
        try home.installEngine("x64-r13")
        let manifest = home.root.appending(path: "bundled.json")
        let archive = home.root.appending(path: "missing.tar.xz")
        let json = #"{"id":"x64-r23","displayName":"x64-r23","arch":"x86_64","minMacOS":"14.0","components":{"wine":{"kind":"engine","url":"\#(archive.absoluteString)","sha256":"00","extract":{"into":"engine"}}}}"#
        try json.write(to: manifest, atomically: true, encoding: .utf8)
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-restart-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let model = home.model()
        model.setupDefaults = defaults
        model.bundledManifestURL = manifest
        return (home, model, defaults, suite)
    }

    @MainActor
    func testAResumedEngineStepDownloadsTheBundledEngineAndDoesNotApproveAnOlderOne() async throws {
        let (home, model, defaults, suite) = try setup()
        defer { home.tearDown(); defaults.removePersistentDomain(forName: suite) }
        model.chooseEngine()
        XCTAssertEqual(model.engine?.id, "x64-r13")
        model.resumeSetup(at: .engine)
        XCTAssertNotEqual(model.enginePhase, .done)
    }

    @MainActor
    func testAnEngineInstalledBeforeAQuitIsCheckedBeforeItIsUsed() async throws {
        let (home, model, defaults, suite) = try setup()
        defer { home.tearDown(); defaults.removePersistentDomain(forName: suite) }
        let fresh = try home.installEngine("x64-r23")
        defaults.set(["x64-r23"], forKey: AppModel.pendingEnginesKey)
        let library = fresh.root.appending(path: "engine/lib/wine/x86_64-unix/winemetal.so")
        try Data().write(to: library)
        let value = Data("0081;00000000;Safari;".utf8)
        _ = value.withUnsafeBytes { setxattr(library.path, "com.apple.quarantine", $0.baseAddress, value.count, 0, 0) }
        model.chooseEngine()
        XCTAssertEqual(model.engine?.id, "x64-r13")
        await model.checkPendingEngines()
        XCTAssertEqual(model.engine?.id, "x64-r13")
        XCTAssertEqual(model.engineUpdate, .blocked("winemetal.so"))
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, "x64-r13")
    }
}

final class EngineLaunchCheckTests: XCTestCase {
    @MainActor
    func testABottleOnAPendingOrBlockedEngineDoesNotLaunchUntilTheEngineIsChecked() async throws {
        let home = try TestSteamHome(engineID: "x64-r23")
        defer { home.tearDown() }
        try home.installEngine("x64-r23")
        try home.install(appid: 620)
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-launch-check-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = home.model()
        model.setupDefaults = defaults
        model.reloadLibrary()
        let bottle = try Bottle.load(home.bottle.url)
        let game = try XCTUnwrap(model.game(620))

        defaults.set(["x64-r23"], forKey: AppModel.blockedEnginesKey)
        XCTAssertNil(model.engine(for: bottle), "a blocked engine is not used")
        XCTAssertNil(model.play(game, withFriends: false))
        XCTAssertNil(model.startingGame)

        defaults.removeObject(forKey: AppModel.blockedEnginesKey)
        defaults.set(["x64-r23"], forKey: AppModel.pendingEnginesKey)
        XCTAssertNil(model.engine(for: bottle), "a pending engine is not used before its check")
        XCTAssertNil(model.run(bottle.driveC.appending(path: "testgame.exe"), in: bottle))
        for _ in 0..<100 where (defaults.stringArray(forKey: AppModel.pendingEnginesKey) ?? []).contains("x64-r23") {
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertEqual(model.engine(for: bottle)?.id, "x64-r23", "the engine is used once its check passed")
    }
}
