import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationLinesTests: XCTestCase {
    private let since = Date(timeIntervalSince1970: 1_000)

    func testAGameThatIsNotRunningSaysSo() {
        let lines = CalibrationStatusView.lines(status: nil, running: false, since: nil, now: since, measured: nil, stopped: false)
        XCTAssertEqual(lines.map(\.text), [T("game.metalFX.progress.notRunning")])
    }

    func testACalibrationStoppedAtTheLimitOfAGameThatQuitSaysBoth() {
        let lines = CalibrationStatusView.lines(status: nil, running: false, since: nil, now: since, measured: nil, stopped: true)
        XCTAssertEqual(lines.map(\.text), [T("game.metalFX.status.stopped", 6), T("game.metalFX.progress.notRunning")])
        let running = CalibrationStatusView.lines(status: nil, running: true, since: since, now: since, measured: nil, stopped: true)
        XCTAssertEqual(running.map(\.text), [T("game.metalFX.status.stopped", 6)])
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

    func testThePageLineNamesTheMeasurementTheStepAndTheFrameRate() throws {
        var status = try XCTUnwrap(MetalFXUpscaling.parseStatus("phase start\nwait 12 60\nsteady 4 20\nwindow 0 4\nsecond 0 6\nfailed 0 6\nagreed 0 2\nfps 58.3\n"))
        let start = CalibrationStatusView.lines(status: status, running: true, since: since, now: since.addingTimeInterval(65), measured: true, stopped: false)
            .map(\.text)
        XCTAssertEqual(start, [T("game.metalFX.status.elapsed", "1:05"), T("game.metalFX.line.start", 12, 60, "58")])
        status = try XCTUnwrap(MetalFXUpscaling.parseStatus("phase measure\nwait 60 60\nsteady 20 20\nwindow 3 4\nsecond 3 6\nfps 47.6\nmeasurement 1 fps 60.0 47.0 46.8 50.0 3.00 3.10 3.00 3.05\n"))
        let measure = CalibrationStatusView.lines(status: status, running: true, since: since, now: since.addingTimeInterval(130), measured: true, stopped: false)
            .map(\.text)
        XCTAssertEqual(measure, [T("game.metalFX.status.elapsed", "2:10"), T("game.metalFX.line.measure", 2, 3, "48")])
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
        MetalFXUpscaling.startCalibration(PlayLink.Target.steam(appid: appid).libraryID, defaults: AppDefaults.standard)
    }

    override func tearDown() {
        AppDefaults.standard.removeObject(forKey: MetalFXUpscaling.calibratingKey)
        AppDefaults.standard.removeObject(forKey: MetalFXUpscaling.overridesKey)
        AppDefaults.standard.removeObject(forKey: MetalFXUpscaling.gameMeasurementsKey)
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
        _ = model.restartSteamForCalibration()
        let restart = try XCTUnwrap(model.calibrationRestart, "an idle Steam without the measurement is not restarted")
        await restart.value
        for _ in 0..<50 where steam.isRunning { try await Task.sleep(for: .milliseconds(100)) }
        XCTAssertFalse(steam.isRunning, "Steam kept running without the measurement")
    }
}

final class CalibrationReportTests: XCTestCase {
    private func sample(_ second: Int, _ fps: Double, measurement: Int, step: Int, metalFX: Bool = true, counted: Bool = true) -> MetalFXUpscaling.CalibrationSample {
        .init(second: second, fps: fps, passes: 3, metalFX: metalFX, heavy: true, steady: true, counted: counted, measurement: measurement, step: step)
    }

    func testTheRunningStepHasItsSamplesAndEveryStepAfterItIsPending() throws {
        let status = try XCTUnwrap(MetalFXUpscaling.parseStatus("phase measure\nwait 60 60\nsteady 20 20\nwindow 2 4\nsecond 3 6\nfailed 0 6\nagreed 0 2\nfps 47.5\n"))
        var samples = (1...80).map { sample($0, 60, measurement: 1, step: 0) }
        samples += [sample(81, 61, measurement: 1, step: 1, counted: false)] + (82...86).map { sample($0, 60, measurement: 1, step: 1) }
        samples += [sample(87, 50, measurement: 1, step: 2, metalFX: false, counted: false), sample(88, 47, measurement: 1, step: 2, metalFX: false),
                    sample(89, 48, measurement: 1, step: 2, metalFX: false)]
        let report = CalibrationReport.make(status: status, samples: samples)
        XCTAssertEqual(report.blocks.map(\.number), [1, 2])
        let first = report.blocks[0]
        XCTAssertEqual(first.state, .running)
        XCTAssertEqual(first.wait.state, .done)
        XCTAssertEqual(first.wait.samples.count, 80)
        XCTAssertEqual(first.steps.map(\.state), [.done, .running, .pending, .pending])
        XCTAssertEqual(first.steps[0].average, 60)
        XCTAssertEqual(first.steps[1].samples.count, 3)
        XCTAssertEqual(first.steps[1].average, 47.5)
        XCTAssertEqual(first.steps.map(\.metalFX), [true, false, false, true])
        XCTAssertEqual(report.blocks[1].state, .pending)
        XCTAssertEqual(report.decisionState, .pending)
        XCTAssertEqual(report.fps, 47.5)
        XCTAssertEqual(report.progress, 2.0 / 11.0, accuracy: 0.001)
    }

    func testFinishedMeasurementsUseTheirOwnAveragesAndTheDecisionEndsTheList() throws {
        let status = try XCTUnwrap(MetalFXUpscaling.parseStatus("""
        phase done
        measurement 1 fps 60.0 47.0 46.8 50.0 3.00 3.10 3.00 3.05
        measurement 2 kept 60.0 47.0 46.8 59.0 3.00 3.10 3.00 3.05 on
        measurement 3 kept 61.0 47.0 46.8 60.0 3.00 3.10 3.00 3.05 on
        decision on 60.0 46.9
        """))
        let report = CalibrationReport.make(status: status, samples: [])
        XCTAssertEqual(report.blocks.map(\.number), [1, 2, 3])
        XCTAssertEqual(report.blocks.map(\.state), [.done, .done, .done])
        XCTAssertEqual(report.blocks[1].steps.map(\.average), [60.0, 47.0, 46.8, 59.0])
        XCTAssertEqual(report.decisionState, .done)
        XCTAssertEqual(report.progress, 1)
    }

    func testTheChartMarksEveryStepOfEveryMeasurement() {
        let samples = [sample(1, 60, measurement: 1, step: 0)] + (2...7).map { sample($0, 60, measurement: 1, step: 1) }
            + (8...13).map { sample($0, 47, measurement: 1, step: 2, metalFX: false) }
        let chart = CalibrationChart(samples: samples)
        XCTAssertEqual(chart.points.count, 13)
        XCTAssertEqual(chart.spans, [CalibrationChart.Span(start: 1, end: 7, measurement: 1, step: 1, metalFX: true),
                                     CalibrationChart.Span(start: 7, end: 13, measurement: 1, step: 2, metalFX: false)])
    }

    func testAWaitSkippedWithMeasureNowShowsTheSteadySecondsItHad() throws {
        let status = try XCTUnwrap(MetalFXUpscaling.parseStatus("phase steady\nwait 60 60\nsteady 0 20\nfailed 1 6\nagreed 0 2\nmeasurement 1 fps 68.0 63.2 55.8 64.1 27.64 22.76 23.73 25.91\n"))
        var samples = (1...70).map { sample($0, 60, measurement: 1, step: 0, counted: $0 > 67) }
        samples += (71...94).map { sample($0, 60, measurement: 1, step: ($0 - 71) / 6 + 1) }
        let wait = CalibrationReport.make(status: status, samples: samples).blocks[0].wait
        XCTAssertEqual(wait.state, .done)
        XCTAssertEqual(wait.played, 60)
        XCTAssertEqual(wait.steady, 3)
    }

    func testTheChartMarksWhereEachStepStarts() {
        let samples = [sample(1, 60, measurement: 1, step: 0)] + (2...7).map { sample($0, 60, measurement: 1, step: 1) }
            + (8...13).map { sample($0, 47, measurement: 1, step: 2, metalFX: false) }
            + (14...19).map { sample($0, 47, measurement: 1, step: 3, metalFX: false) }
        XCTAssertEqual(CalibrationChart(samples: samples).marks, [CalibrationChart.Mark(second: 1, step: 1), CalibrationChart.Mark(second: 7, step: 2),
                                                                   CalibrationChart.Mark(second: 13, step: 3)])
    }
}
