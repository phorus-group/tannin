import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationLinesTests: XCTestCase {
    private let running = MetalFXUpscaling.RunningCalibration(started: Date(), context: .init(engine: "", gpu: ""),
                                                              screen: GameScreen(size: PixelSize(3456, 2234), refreshRate: 120),
                                                              before: .init(scale: .half, source: .tannin), next: .half)

    private func lines(_ status: MetalFXUpscaling.Status?, running live: Bool = true, age: TimeInterval = 0, measured: Bool? = nil, passes: Double? = nil) -> [String] {
        let now = Date()
        return CalibrationStatusView.lines(running, status: status, running: live, since: now.addingTimeInterval(-age), now: now, measured: measured, passes: passes)
    }

    func testAGameThatIsNotRunningSaysSo() {
        XCTAssertEqual(lines(nil, running: false), [T("game.metalFX.progress.notRunning")])
    }

    func testARunningGameWithoutTheVariablesIsNotMeasured() {
        XCTAssertEqual(lines(nil, measured: false), [T("game.metalFX.status.notMeasured")])
        XCTAssertEqual(lines(nil, age: 5), [T("game.metalFX.status.waiting")])
    }

    func testTheLineNamesTheResolutionTheSecondsAndTheFrameRateOfNow() {
        var status = MetalFXUpscaling.Status(phase: .measure)
        status.window = .init(1, 3)
        status.second = .init(5, 10)
        status.fps = 60.4
        XCTAssertEqual(lines(status), [T("game.metalFX.line.measure", UpscalingText.size(PixelSize(1728, 1117)), 15, 30, "60")])
    }

    func testTheLineNamesTheSizeOfTheSceneWhenTheGameDrawsItSmaller() {
        var calibration = running
        calibration.next = .full
        var status = MetalFXUpscaling.Status(phase: .measure)
        status.window = .init(1, 3)
        status.second = .init(7, 10)
        status.fps = 62
        let whole = UpscalingText.size(PixelSize(3456, 2234)), small = UpscalingText.size(PixelSize(1728, 1117))
        func line(_ scene: PixelSize?) -> String? {
            CalibrationStatusView.lines(calibration, status: status, running: true, since: nil, now: Date(), measured: nil, passes: 78, scene: scene).first
        }
        XCTAssertEqual(line(PixelSize(1728, 1117)), T("game.metalFX.line.measure", T("game.metalFX.line.scene", whole, small), 17, 30, "62"))
        XCTAssertEqual(line(PixelSize(3456, 2234)), T("game.metalFX.line.measure", whole, 17, 30, "62"))
        XCTAssertEqual(line(nil), T("game.metalFX.line.measure", whole, 17, 30, "62"))
    }

    func testAGameThatStoppedDrawingIsNamedAndNotShownAsProgress() {
        var status = MetalFXUpscaling.Status(phase: .start)
        status.wait = .init(3, 60)
        status.fps = 17
        status.paused = true
        status.idle = 20
        XCTAssertEqual(lines(status), [T("game.metalFX.status.paused")], "no seconds and no frame rate while nothing is counted")
        status.idle = 300
        XCTAssertEqual(lines(status), [T("game.metalFX.status.still", 5)])
    }

    func testAGameThatDrawsNothingIsNamedAndNotWaitedForSilently() {
        XCTAssertEqual(lines(nil, age: 61), [T("game.metalFX.status.nothing", 61)])
        XCTAssertEqual(lines(nil, age: 59), [T("game.metalFX.status.waiting")])
        XCTAssertEqual(lines(nil, age: 61, measured: false), [T("game.metalFX.status.notMeasured")])
    }

    func testAScreenThatDrawsAlmostNothingIsNamed() {
        var status = MetalFXUpscaling.Status(phase: .steady)
        status.steady = .init(0, 20)
        XCTAssertEqual(lines(status, passes: 1).last, T("game.metalFX.status.little"))
        XCTAssertEqual(lines(status, passes: 33).last, T("game.metalFX.line.play"), "during the wait the page says to be in the game")
    }

    @MainActor
    func testTheStepsFollowTheScreenOfThisStartNotTheOneOfTheLastStart() {
        var settings = BottleSettings(name: "testname", engineID: "testengine")
        settings.autoScale = true
        settings.scaleSynced = "y,192"
        XCTAssertFalse(AppModel.usesRetinaPixels(settings, backingScale: 1), "the last start was on a Retina screen, this one is not")
        settings.scaleSynced = "n,96"
        XCTAssertTrue(AppModel.usesRetinaPixels(settings, backingScale: 2))
        settings.autoScale = false
        settings.dpiScale = 192
        XCTAssertTrue(AppModel.usesRetinaPixels(settings, backingScale: 1), "a scale set by hand stays")
        XCTAssertTrue(AppModel.usesRetinaPixels(nil, backingScale: 2))
    }

    @MainActor
    func testAStepTheGameDidNotFollowIsNeverShownAsAMeasurementOfThatSize() {
        let screen = running.screen, small = UpscalingText.size(PixelSize(1728, 1117)), whole = UpscalingText.size(screen.size)
        let saved = StepResult(scale: .full, size: screen.size, window: screen.size, screen: screen.size, scene: PixelSize(1728, 1117), fps: 62.2, gpu: 15.9)
        let drawn = StepResult(scale: .full, size: screen.size, window: screen.size, screen: screen.size, scene: screen.size, fps: 18.2, gpu: 54.9)
        let half = StepResult(scale: .half, size: PixelSize(1728, 1117), window: screen.size, screen: screen.size, scene: PixelSize(1728, 1117), fps: 60.3, gpu: 16.5)
        var live = running
        live.steps = [half, saved]
        let next = CalibrationStatusView.nextText(live, running: true)
        XCTAssertEqual(next, T("game.metalFX.next.kept", whole, small, "62.2", small) + " " + T("game.metalFX.next.save"))
        live.steps = []
        live.moved = true
        XCTAssertEqual(CalibrationStatusView.nextText(live, running: true), T("game.metalFX.next.moved", small) + " " + T("game.metalFX.next.save"))
        live.moved = false
        live.steps = [drawn]
        XCTAssertEqual(CalibrationStatusView.nextText(live, running: true), T("game.metalFX.next", "18.2", whole, small) + " " + T("game.metalFX.next.save"))
        XCTAssertEqual(CalibrationStatusView.nextText(live, running: false), T("game.metalFX.next", "18.2", whole, small))
        let done = MetalFXUpscaling.GameCalibration(date: Date(), context: running.context, screen: screen, steps: [half, saved], limit: 57, outcome: .chosen(.half),
                                                    before: running.before)
        let rows = UpscalingDetailsSheet.sections(done)[1].rows
        XCTAssertEqual(rows[1].0, T("metalFX.details.asked", whole))
        XCTAssertTrue(rows[1].1.hasPrefix(T("game.metalFX.check.kept", small, "62.2")), rows[1].1)
        XCTAssertEqual(rows[0].0, small)
        XCTAssertEqual(UpscalingDetailsSheet.sections(done)[2].rows[1].1, T("metalFX.details.why.kept"))
        XCTAssertEqual(CalibrationStepRow.texts(saved, limit: 57, kept: true), [T("game.metalFX.check.kept", small, "62.2")])
        XCTAssertEqual(CalibrationStepRow.texts(half, limit: 57, kept: false), [T("game.metalFX.check.done", "60.3", "16.5", 30), T("game.metalFX.check.smooth")])
        XCTAssertEqual(CalibrationStepRow.texts(saved, limit: 57, kept: false),
                       [T("game.metalFX.check.done", "62.2", "15.9", 30), T("game.metalFX.check.scene", small), T("game.metalFX.check.smooth")],
                       "a scene smaller than the window is named also when the step counts")
        XCTAssertEqual(CalibrationStepRow.texts(half, limit: 57, kept: false, verdict: 56), [T("game.metalFX.check.done", "60.3", "16.5", 30),
                       T("game.metalFX.check.close", "56.0"), T("game.metalFX.check.slow")])
        var own = done
        own.steps = [saved]
        own.outcome = .chosen(.full)
        func page() -> [String] {
            UpscalingSwitch.lines(.init(scale: .full, source: .game), calibration: own, screen: screen, context: running.context, others: false)
        }
        let sizes = T("game.metalFX.manual.scene", small)
        own.steps[0].fps = 61.1
        own.steps[0].gpu = 14.26
        let game = page()
        XCTAssertEqual(game.prefix(3), [T("game.metalFX.use.full", whole), sizes, T("game.metalFX.manual.measured", "61.1")])
        XCTAssertEqual(game.count, 4)
        XCTAssertTrue(game[3].hasPrefix(T("game.metalFX.manual.keep")), game[3])
        XCTAssertTrue(game[3].contains(UpscalingText.size(PixelSize(2228, 1440))), game[3])
        own.steps[0].fps = 110
        own.steps[0].gpu = 7.8
        let light = page()
        XCTAssertTrue(light[3].contains(UpscalingText.size(PixelSize(2785, 1800))), light[3])
        XCTAssertTrue(light[3].contains("58") || light[3].contains("57"), light[3])
        for line in game + light { XCTAssertFalse(line.lowercased().contains("calibrate again"), line) }
    }

    @MainActor
    func testEachReasonAppearsOnlyWhereItsNumbersSayIt() {
        let display = GameScreen(size: PixelSize(3456, 2234), refreshRate: 60)
        func why(_ chosen: RenderScale, _ steps: [(RenderScale, Double, Double, Double)]) -> String? {
            let results = steps.map { scale, fps, gpu, share in
                let size = scale.size(of: display.size)
                return StepResult(scale: scale, size: size, window: display.size, screen: display.size,
                                  scene: PixelSize(Int(Double(size.width) * share), Int(Double(size.height) * share)), fps: fps, gpu: gpu)
            }
            let limit = UpscalingRule.limit(results, steps: display.steps, refreshRate: display.refreshRate)
            let done = MetalFXUpscaling.GameCalibration(date: Date(), context: running.context, screen: display, steps: results, limit: limit, outcome: .chosen(chosen), before: running.before)
            return UpscalingDetailsSheet.sections(done).last?.rows.first { $0.0 == T("metalFX.details.why") }?.1
        }
        let up = RenderScale(2, 3)
        XCTAssertEqual(why(.full, [(.full, 59, 15, 1)]), T("metalFX.details.why.full"))
        XCTAssertEqual(why(.half, [(.full, 20, 50, 1), (.half, 58, 16, 1), (up, 50, 20, 1)]), T("metalFX.details.why.highest"), "58 fps at the lowest resolution is above 57")
        XCTAssertEqual(why(.half, [(.full, 20, 50, 1), (.half, 58, 17, 1)]), T("metalFX.details.why.estimated"))
        XCTAssertEqual(why(.half, [(.full, 20, 50, 1), (.half, 58, 10, 1), (up, 58, 10, 0.75)]), T("metalFX.details.why.kept"))
        XCTAssertEqual(why(.full, [(.full, 59, 15, 0.5)]), T("metalFX.details.why.scene") + " " + T("game.metalFX.manual.scene", UpscalingText.size(PixelSize(1728, 1117))))
        XCTAssertEqual(why(.half, [(.full, 20, 50, 1), (.half, 40, 25, 1), (up, 30, 33, 1)]), T("metalFX.details.why.lowest", "57.0"))
        XCTAssertEqual(why(.full, [(.full, 40, 24, 0.5), (.half, 40, 24, 1)]), T("metalFX.details.why.lowest", "57.0") + " " + T("game.metalFX.manual.scene", UpscalingText.size(PixelSize(1728, 1117))))
        XCTAssertEqual(why(.half, [(.full, 20, 50, 1)]), T("metalFX.details.why.nothing"))
        func mac(_ total: Double, games: Int = 0) -> String? {
            let mac = MetalFXUpscaling.MacCalibration(date: Date(), gpu: "", screen: display, steps: [.init(scale: .half, draw: total, upscale: 0)], limit: 17.5, chosen: .half, games: games, before: running.before)
            return UpscalingDetailsSheet.sections(mac).last?.rows.last?.1
        }
        XCTAssertEqual(mac(12), T("metalFX.details.macWhy.scene"))
        XCTAssertEqual(mac(30), T("metalFX.details.macWhy.lowest"))
        XCTAssertEqual(mac(30, games: 2), T("metalFX.details.macWhy.games", 2))
    }

    @MainActor
    func testTheAdviceSaysNoChangeOnlyForAGameThatIsSmoothOrThatTheGPUDoesNotLimit() {
        let display = GameScreen(size: PixelSize(3456, 2234), refreshRate: 60)
        for fps in stride(from: 10.0, through: 60, by: 2) {
            for gpu in stride(from: 2.0, through: 1000 / fps, by: 2) {
                let step = StepResult(scale: .full, size: PixelSize(1600, 900), window: display.size, screen: display.size, scene: PixelSize(1600, 900), fps: fps, gpu: gpu)
                let text = UpscalingText.manual(ManualResolution(step: step, screen: display), screen: display, upscales: true)
                guard text[0].hasPrefix(T("game.metalFX.manual.keep")) else { continue }
                XCTAssertTrue(fps >= 57 || text[0].contains(T("game.metalFX.manual.keep.processor")), "\(fps) fps, \(gpu) ms: \(text)")
                if text[0].contains(T("game.metalFX.manual.keep.processor")) { XCTAssertTrue(gpu <= 1000 / 57.0 || gpu < 700 / fps, "\(fps) fps, \(gpu) ms") }
            }
        }
    }

    @MainActor
    func testThePageSaysWhatIsUsedWhereItComesFromAndWhatCalibrationChose() throws {
        let screen = running.screen
        let step = StepResult(scale: .half, size: PixelSize(1728, 1117), window: screen.size, screen: screen.size, scene: PixelSize(1728, 1117), fps: 60.5, gpu: 16.5)
        let done = MetalFXUpscaling.GameCalibration(date: Date(), context: running.context, screen: screen, steps: [step], limit: 57, outcome: .chosen(.half), before: running.before)
        func page(_ now: MetalFXUpscaling.Setting, _ calibration: MetalFXUpscaling.GameCalibration?, engine: String = "", others: Bool = false) -> [String] {
            UpscalingSwitch.lines(now, calibration: calibration, screen: screen, context: .init(engine: engine, gpu: ""), others: others)
        }
        let small = UpscalingText.size(PixelSize(1728, 1117)), whole = UpscalingText.size(screen.size)
        let half = T("game.metalFX.use.upscaled", small, whole)
        XCTAssertEqual(page(.init(scale: .half, source: .game), done), [half, T("game.metalFX.from.game", "60.5")])
        XCTAssertEqual(page(.init(scale: .half, source: .tannin), nil), [half, T("game.metalFX.from.tannin")])
        XCTAssertEqual(page(.init(scale: .half, source: .tannin), nil, others: true), [half, T("game.metalFX.changed.screen")])
        XCTAssertEqual(page(.init(scale: .full, source: .gameByHand), done),
                       [T("game.metalFX.use.full", whole), T("game.metalFX.from.gameByHand"), T("game.metalFX.calibratedOther", small + " (50%)")])
        XCTAssertEqual(page(.init(scale: .half, source: .game), done, engine: "new").last, T("game.metalFX.changed.engine"))
        var fixed = done
        fixed.outcome = .notPossible(PixelSize(1600, 900))
        fixed.steps = [StepResult(scale: .full, size: PixelSize(1600, 900), window: PixelSize(3456, 1944), screen: screen.size, scene: PixelSize(1600, 900), fps: 74, gpu: 13.5)]
        XCTAssertEqual(page(.init(scale: .full, source: .gameByHand), fixed).prefix(3),
                       [T("game.metalFX.manual.title"), T("game.metalFX.manual.why", UpscalingText.size(PixelSize(1600, 900))), T("game.metalFX.manual.byHand", whole + " (full)")], "one resolution in use and what was set by hand")
        XCTAssertFalse(page(.init(scale: .full, source: .gameByHand), fixed).contains { $0.contains("MetalFX") })
        let text = page(.init(scale: .full, source: .game), fixed)
        XCTAssertEqual(text[0], T("game.metalFX.manual.title"))
        XCTAssertEqual(text[1], T("game.metalFX.manual.why", UpscalingText.size(PixelSize(1600, 900))))
        let better = UpscalingText.size(PixelSize(1671, 1080))
        XCTAssertTrue(text.contains { $0.contains(better) && $0.contains("62") }, "\(text)")
        XCTAssertTrue(text.contains(T("game.metalFX.manual.upscales", better, whole)), "\(text)")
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
        try Data(MetalFXUpscaling.limitVariable.utf8).write(to: dll)
        try home.install(appid: appid)
        MetalFXUpscaling.startCalibration(MetalFXUpscaling.Game.steam(appid).id, screen: GameScreen(size: PixelSize(3456, 2234), refreshRate: 120),
                                          context: .init(engine: "", gpu: ""), defaults: AppDefaults.standard)
    }

    override func tearDown() {
        AppDefaults.standard.removeObject(forKey: MetalFXUpscaling.runningKey)
    }

    @MainActor
    func testSteamStartedByTheAppCarriesTheMeasurementOfTheCalibratingGame() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try calibrating(home, appid: 620)
        let model = home.model()
        try XCTSkipUnless(model.upscalingSupported, "MetalFX is not supported here")
        model.reloadLibrary()
        let env = model.steamEnvironment(for: try XCTUnwrap(model.steamBottle))
        XCTAssertTrue(MetalFXUpscaling.measures(.steam(620), environment: env))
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
        XCTAssertEqual(model.gameMeasured(.steam(620)), false)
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
