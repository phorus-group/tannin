import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationSteamStartTests: XCTestCase {
    override func tearDown() {
        AppDefaults.standard.removeObject(forKey: MetalFXUpscaling.calibratingKey)
        AppDefaults.standard.removeObject(forKey: MetalFXUpscaling.overridesKey)
        AppDefaults.standard.removeObject(forKey: MetalFXUpscaling.gameMeasurementsKey)
    }

    @MainActor private func calibrating(_ home: TestSteamHome, engine: InstalledEngine? = nil) throws {
        var bottle = try Bottle.load(home.bottle.url)
        bottle.settings.renderer = .dxmt
        bottle.settings.rendererExplicit = true
        try bottle.save()
        try home.installWineStandIn(in: engine ?? home.engine)
        try home.install(appid: 620, name: "testgame", installdir: "testgame")
        try home.install(appid: 730, name: "testgame2", installdir: "testgame2")
        for appid in [730, 620] {
            MetalFXUpscaling.startCalibration(PlayLink.Target.steam(appid: appid).libraryID, defaults: AppDefaults.standard)
        }
    }

    private func assertMeasuresBothGames(_ env: [String: String]?, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertNil(env?[MetalFXUpscaling.measureVariable], file: file, line: line)
        XCTAssertTrue(MetalFXUpscaling.measures(appid: 620, environment: env ?? [:]), "Steam measures every calibrating game", file: file, line: line)
        XCTAssertTrue(MetalFXUpscaling.measures(appid: 730, environment: env ?? [:]), "Steam measures every calibrating game", file: file, line: line)
        XCTAssertEqual(env?[MetalFXUpscaling.keepVariable], String(MetalFXUpscaling.keepRatio), file: file, line: line)
    }

    @MainActor
    func testTheSteamWindowStartsSteamWithTheMeasurementOfEveryCalibratingGame() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home)
        let model = home.model()
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        model.startSteamWindow()
        assertMeasuresBothGames(try await home.runningSteamEnvironment())
    }

    @MainActor
    func testRepairStartsSteamWithTheMeasurement() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home)
        let model = home.model()
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        let start = Task { await model.firstStartSteam(try! Bottle.load(home.bottle.url)) }
        defer { start.cancel() }
        assertMeasuresBothGames(try await home.runningSteamEnvironment())
    }

    @MainActor
    func testAPlayLinkStartsSteamWithTheMeasurementOfEveryCalibratingGame() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home)
        let model = home.model()
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        model.reloadLibrary()
        model.handle(PlayLink.url(for: .steam(appid: 620), token: PlayLink.token(in: home.paths)))
        XCTAssertEqual(model.startingGame, 620)
        assertMeasuresBothGames(try await home.runningSteamEnvironment())
    }

    @MainActor
    func testAppStartStartsSteamWithTheMeasurementAfterTheEngineMove() async throws {
        let home = try TestSteamHome(engineID: "x64-r27")
        defer { home.tearDown() }
        let old = try home.installEngine("x64-r27")
        let new = try home.installEngine("x64-r28")
        try home.installWineStandIn(in: old)
        try calibrating(home, engine: new)
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-startup-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(false, forKey: AppSettings.updateGameListKey)
        defaults.set(true, forKey: AppSettings.startSteamKey)
        let model = AppModel(paths: home.paths, startup: .init(settings: defaults, standard: defaults, gameDirectories: { [] },
                                                               gameListUpdater: { _ in }))
        model.launched(menuBarStart: false)
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        let env = try await home.runningSteamEnvironment()
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, "x64-r28", "the bottle moved to the new engine")
        XCTAssertEqual(env?["TANNIN_TEST_ENGINE"], "x64-r28", "Steam started on the new engine")
        assertMeasuresBothGames(env)
        withExtendedLifetime(model) {}
    }

    @MainActor
    func testAnIdleSteamMeasuringOneOfTwoGamesIsRestarted() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home)
        let model = home.model()
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        model.reloadLibrary()
        let steam = Process()
        steam.executableURL = home.steamRoot.appending(path: "steam.exe")
        steam.arguments = ["60"]
        steam.environment = ["WINEPREFIX": home.bottle.url.path, "WINEMSYNC": "0", "WINEESYNC": "0",
                             MetalFXUpscaling.variable: "auto", MetalFXUpscaling.keepVariable: String(MetalFXUpscaling.keepRatio),
                             MetalFXUpscaling.compatdbVariable: "exe=steam:620;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\620"]
        steam.currentDirectoryURL = home.bottle.driveC
        try steam.run()
        defer { home.stop(steam) }
        try await Task.sleep(for: .milliseconds(300))
        model.steamRunning = true
        _ = model.restartSteamForCalibration()
        let restart = try XCTUnwrap(model.calibrationRestart, "a Steam that measures only one of two calibrating games is restarted")
        await restart.value
        for _ in 0..<50 where steam.isRunning { try await Task.sleep(for: .milliseconds(100)) }
        XCTAssertFalse(steam.isRunning)
    }

    @MainActor
    func testTheRestartIsTriedAgainAfterSteamDidNotStop() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home)
        let model = home.model()
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        model.reloadLibrary()
        let steam = try home.startSteam(respawning: true)
        try await Task.sleep(for: .milliseconds(300))
        model.steamRunning = true
        let restart = model.restartSteamForCalibration()
        XCTAssertNotNil(restart)
        await restart?.value
        XCTAssertTrue(steam.isRunning, "the stand-in Steam starts again after each stop")
        XCTAssertTrue(model.steamRunning)
        XCTAssertNotNil(model.restartSteamForCalibration(), "a Steam that did not stop is restarted again at the next check")
        home.stop(steam)
    }
}
