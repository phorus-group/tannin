import XCTest
@testable import TanninKit
@testable import TanninApp

final class TwoSteamTests: XCTestCase {
    private static let second = "Steam (Apple silicon)"

    @MainActor
    private func withBothSteams(_ body: (TestSteamHome, AppModel, Bottle) async throws -> Void) async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"] ?? "tannin-tests")-two-steams-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try home.install(appid: 620)
        try home.installWineStandIn(in: home.engine)
        let arm = try home.installARM64Engine()
        let bottle = try home.installSecondSteam(Self.second, engine: arm)
        setenv(WineLoaderHelper.environmentKey, home.helper.path, 1)
        defer {
            unsetenv(WineLoaderHelper.environmentKey)
            _ = ProcessTable.terminate(ProcessTable.processes(ofPrefix: bottle.url))
        }
        let model = home.model()
        model.settingsDefaults = defaults
        model.setupDefaults = defaults
        model.appleSiliconMac = true
        model.bundledARM64ManifestURL = nil
        model.reloadLibrary()
        model.setEngineChoice(.appleSilicon, for: 620)
        try await body(home, model, bottle)
    }

    @MainActor
    private func wait(_ what: String, _ done: () -> Bool) async throws {
        for _ in 0..<150 where !done() { try await Task.sleep(for: .milliseconds(100)) }
        XCTAssertTrue(done(), what)
    }

    @MainActor
    func testTheAppFollowsTheSteamThatRuns() async throws {
        try await withBothSteams { _, model, second in
            model.startSteamWindow(second)
            try await wait("the second Steam runs") { WineRunner.steamIsRunning(inPrefix: second.url) }
            await model.refreshProcesses()
            XCTAssertTrue(model.steamRunning)
            XCTAssertEqual(model.runningSteam?.name, Self.second)
            XCTAssertEqual(model.runningSteamEngine, T("engine.choice.appleSilicon"))
        }
    }

    @MainActor
    func testOpenSteamShowsTheRunningSteamAndStartsNoSecondOne() async throws {
        try await withBothSteams { home, model, second in
            model.startSteamWindow(second)
            try await wait("the second Steam runs") { WineRunner.steamIsRunning(inPrefix: second.url) }
            await model.refreshProcesses()
            await model.openSteam()?.value
            XCTAssertFalse(WineRunner.steamIsRunning(inPrefix: home.bottle.url))
            let asked = try String(contentsOf: second.url.appending(path: "asked.txt"), encoding: .utf8)
            XCTAssertTrue(asked.contains("open/main"), asked)
        }
    }

    @MainActor
    func testStartingOneSteamStopsTheOther() async throws {
        try await withBothSteams { home, model, second in
            model.startSteamWindow(second)
            try await wait("the second Steam runs") { WineRunner.steamIsRunning(inPrefix: second.url) }
            model.startSteamWindow()
            try await wait("the first Steam runs") { WineRunner.steamIsRunning(inPrefix: home.bottle.url) }
            XCTAssertFalse(WineRunner.steamIsRunning(inPrefix: second.url))
            XCTAssertNil(model.alert)
        }
    }

    @MainActor
    func testQuitSteamStopsTheSteamThatRuns() async throws {
        try await withBothSteams { _, model, second in
            model.startSteamWindow(second)
            try await wait("the second Steam runs") { WineRunner.steamIsRunning(inPrefix: second.url) }
            await model.refreshProcesses()
            model.quitSteam()
            try await wait("the second Steam stops") { !WineRunner.steamIsRunning(inPrefix: second.url) }
        }
    }

    @MainActor
    func testStopEndsAGameOfTheSecondSteam() async throws {
        try await withBothSteams { home, model, second in
            let process = try home.startGame(in: second)
            try await Task.sleep(for: .milliseconds(200))
            await model.refreshProcesses()
            XCTAssertNotNil(model.runningGames[620])
            XCTAssertEqual(model.gameBottle(620)?.name, Self.second)
            model.setEngineChoice(.intel, for: 620)
            model.stop(try XCTUnwrap(model.game(620)))
            try await wait("the game ends") { !process.isRunning }
        }
    }

    @MainActor
    func testARunningGameIsNamedAndNotClosedWithItsSteam() async throws {
        try await withBothSteams { home, model, second in
            model.startSteamWindow(second)
            try await wait("the second Steam runs") { WineRunner.steamIsRunning(inPrefix: second.url) }
            let process = try home.startGame(in: second)
            try await Task.sleep(for: .milliseconds(200))
            await model.refreshProcesses()

            XCTAssertNil(model.startSteamWindow())
            XCTAssertEqual(model.alert?.title, T("steam.other.game", "testgame"))
            model.alert = nil
            model.setEngineChoice(.intel, for: 620)
            XCTAssertNil(model.play(try XCTUnwrap(model.game(620)), withFriends: false))
            XCTAssertEqual(model.alert?.title, T("steam.other.game", "testgame"))
            model.alert = nil
            model.quitSteam()
            XCTAssertEqual(model.alert?.title, T("steam.other.game", "testgame"))
            try await Task.sleep(for: .seconds(1))
            XCTAssertTrue(WineRunner.steamIsRunning(inPrefix: second.url))
            XCTAssertTrue(process.isRunning)
        }
    }

    @MainActor
    func testShowLogAndTheDetailsUseTheBottleOfTheGame() async throws {
        try await withBothSteams { home, model, _ in
            XCTAssertEqual(model.gameBottle(620)?.name, Self.second)
            model.startTimes[620] = Date(timeIntervalSinceNow: -60)
            try FileManager.default.createDirectory(at: home.paths.logs, withIntermediateDirectories: true)
            try "testline second".write(to: home.paths.logs.appending(path: "2026-01-01T000000Z-\(Self.second)-steam.exe.log"), atomically: true, encoding: .utf8)
            try "testline first".write(to: home.paths.logs.appending(path: "2026-01-01T000001Z-Steam-steam.exe.log"), atomically: true, encoding: .utf8)
            model.openGameLog(620, title: "testgame")
            XCTAssertEqual(model.logText, "testline second")
            XCTAssertEqual(model.logSubject, Self.second)
        }
    }

    @MainActor
    func testUpscalingFollowsTheEngineOfTheGame() async throws {
        try await withBothSteams { home, model, second in
            try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
            XCTAssertFalse(model.upscalingApplies(620))
            let dll = home.paths.engine("arm64-r30").appending(path: "engine/lib/wine/dxgi/dxmt/aarch64-windows/d3d11.dll")
            try FileManager.default.createDirectory(at: dll.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(MetalFXUpscaling.keepVariable.utf8).write(to: dll)
            var settings = second.settings
            settings.renderer = .dxmt
            try Bottle(url: second.url, settings: settings).save()
            model.reloadBottles()
            XCTAssertTrue(model.upscalingApplies(620))
        }
    }

    @MainActor
    func testANewSteamBottleGetsTheNewestEngine() async throws {
        try await withBothSteams { home, model, second in
            try FileManager.default.removeItem(at: second.url)
            model.reloadBottles()
            let file = home.root.appending(path: "arm64.json")
            try JSONEncoder().encode(EngineManifest(id: "arm64-r31", displayName: "arm64-r31", arch: "arm64", minMacOS: "14.0", components: [:])).write(to: file)
            model.bundledARM64ManifestURL = file
            await model.setUpSteamBottle(for: .appleSilicon, then: try XCTUnwrap(model.game(620)))?.value
            XCTAssertTrue(FileManager.default.fileExists(atPath: home.paths.engine("arm64-r31").path))
        }
    }

    @MainActor
    func testANewAppleSiliconEngineIsOfferedAndItsBottleMoves() async throws {
        try await withBothSteams { home, model, second in
            let manifest = EngineManifest(id: "arm64-r31", displayName: "arm64-r31", arch: "arm64", minMacOS: "14.0", components: [:])
            let file = home.root.appending(path: "arm64.json")
            try JSONEncoder().encode(manifest).write(to: file)
            model.bundledARM64ManifestURL = file
            model.checkEngineUpdate()
            XCTAssertEqual(model.engineUpdate, .available)

            try home.installARM64Engine("arm64-r31")
            await model.moveBottlesToEngine()
            XCTAssertEqual(try Bottle.load(second.url).settings.engineID, "arm64-r31")
            XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, home.engine.id)
        }
    }
}
