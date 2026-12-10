import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationLinesTests: XCTestCase {
    private let since = Date(timeIntervalSince1970: 1_000)

    func testAGameThatIsNotRunningSaysSo() {
        let lines = CalibrationStatusView.lines(status: nil, running: false, since: nil, now: since, measured: nil, stopped: false)
        XCTAssertEqual(lines.map(\.text), [T("game.metalFX.progress.notRunning")])
    }

    func testARunningGameWithoutTheVariablesIsNotMeasured() {
        let lines = CalibrationStatusView.lines(status: nil, running: true, since: since, now: since.addingTimeInterval(2), measured: false, stopped: false)
        XCTAssertEqual(lines.map(\.text), [T("game.metalFX.status.notMeasured")])
    }

    func testARunningGameWithNoStateFileAfterAFewSecondsIsNotMeasured() {
        let early = CalibrationStatusView.lines(status: nil, running: true, since: since, now: since.addingTimeInterval(5), measured: nil, stopped: false)
        XCTAssertEqual(early.map(\.text), [T("game.metalFX.status.waiting")])
        let late = CalibrationStatusView.lines(status: nil, running: true, since: since, now: since.addingTimeInterval(30), measured: true, stopped: false)
        XCTAssertEqual(late.map(\.text), [T("game.metalFX.status.notMeasured")])
    }

    func testTheLiveValuesOfTheStateFileAreShown() throws {
        var status = try XCTUnwrap(MetalFXUpscaling.parseStatus("phase start\nwait 12 60\nsteady 4 20\nwindow 0 4\nsecond 0 6\nfailed 1 6\nagreed 0 2\n"))
        let start = CalibrationStatusView.lines(status: status, running: true, since: since, now: since.addingTimeInterval(65), measured: true, stopped: false)
            .map(\.text)
        XCTAssertEqual(start, [T("game.metalFX.status.elapsed", "1:05"), T("game.metalFX.status.start", 12, 60),
                               T("game.metalFX.status.steady", 4, 20), T("game.metalFX.status.results", 0, 2),
                               T("game.metalFX.status.failed", 1, 6)])
        status = try XCTUnwrap(MetalFXUpscaling.parseStatus("phase measure\nwait 60 60\nsteady 20 20\nwindow 2 4\nsecond 3 6\nfailed 0 6\nagreed 1 2\n"))
        let measure = CalibrationStatusView.lines(status: status, running: true, since: since, now: since.addingTimeInterval(130), measured: true, stopped: false)
            .map(\.text)
        XCTAssertTrue(measure.contains(T("game.metalFX.status.without", 2, 4, 3, 6)), "\(measure)")
        XCTAssertTrue(measure.contains(T("game.metalFX.status.results", 1, 2)), "\(measure)")
    }
}

final class CalibrationSteamTests: XCTestCase {
    @MainActor private func calibrating(_ home: TestSteamHome, appid: Int) throws {
        var bottle = try Bottle.load(home.bottle.url)
        bottle.settings.renderer = .dxmt
        bottle.settings.rendererExplicit = true
        try bottle.save()
        let dll = home.engine.engineDir.appending(path: "lib/wine/dxgi/dxmt/x86_64-windows/d3d11.dll")
        try FileManager.default.createDirectory(at: dll.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(MetalFXUpscaling.keepVariable.utf8).write(to: dll)
        try home.install(appid: appid)
        MetalFXUpscaling.startCalibration(PlayLink.Target.steam(appid: appid).libraryID, defaults: .standard)
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: MetalFXUpscaling.calibratingKey)
        UserDefaults.standard.removeObject(forKey: MetalFXUpscaling.overridesKey)
        UserDefaults.standard.removeObject(forKey: MetalFXUpscaling.gameMeasurementsKey)
    }

    @MainActor
    func testSteamStartedByTheAppCarriesTheMeasurementOfTheCalibratingGame() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home, appid: 620)
        let model = home.model()
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        let env = model.calibrationEnvironment(for: try XCTUnwrap(model.steamBottle))
        XCTAssertEqual(env[MetalFXUpscaling.measureVariable], "C:\\tannin\\metalfx\\620")
    }

    @MainActor
    func testAGameStartedWithoutTheMeasurementIsReported() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home, appid: 620)
        let model = home.model()
        model.reloadLibrary()
        try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        XCTAssertEqual(model.gameMeasured(620), false)
    }

    @MainActor
    func testAnIdleSteamWithoutTheMeasurementIsRestarted() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home, appid: 620)
        let model = home.model()
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        model.reloadLibrary()
        let steam = try home.startSteam()
        try await Task.sleep(for: .milliseconds(300))
        await model.refreshProcesses()
        XCTAssertTrue(model.steamRunning)
        await model.restartSteamForCalibration()?.value
        for _ in 0..<450 where steam.isRunning { try await Task.sleep(for: .milliseconds(100)) }
        XCTAssertFalse(steam.isRunning, "Steam kept running without the measurement")
    }
}
