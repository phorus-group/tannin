import XCTest
@testable import TanninKit

final class MetalFXUpscalingTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!
    private var bottle: URL!
    private let game = MetalFXUpscaling.Game.steam(10)
    private let screen = GameScreen(size: PixelSize(3456, 2234), refreshRate: 120)
    private let context = MetalFXUpscaling.Context(engine: "testengine", gpu: "testgpu")

    override func setUp() {
        suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-metalfx-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        bottle = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/tannin-metalfx-\(UUID().uuidString)")
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: bottle)
    }

    private func step(_ scale: RenderScale, fps: Double, gpu: Double = 0, scene: PixelSize? = nil, on screen: GameScreen? = nil) -> StepResult {
        let screen = screen ?? self.screen
        let size = scale.size(of: screen.size)
        return StepResult(scale: scale, size: size, window: screen.size, screen: screen.size, scene: scene ?? size, fps: fps, gpu: gpu)
    }

    private func decide(refreshRate: Int = 120, steps: [RenderScale] = RenderScale.steps, _ play: (RenderScale) -> StepResult) -> (RenderScale, [RenderScale]) {
        var results: [StepResult] = []
        for _ in 0..<20 {
            switch UpscalingRule.next(results, steps: steps, refreshRate: refreshRate) {
            case .choose(let scale): return (scale, results.map(\.scale))
            case .measure(let scale): results.append(play(scale))
            }
        }
        XCTFail("the rule never ended")
        return (.full, [])
    }

    private func gpuBound(_ fullMilliseconds: Double) -> (RenderScale) -> StepResult {
        { scale in
            let gpu = fullMilliseconds * (0.15 + 0.85 * pow(scale.value, 2))
            return self.step(scale, fps: 1000 / gpu, gpu: gpu)
        }
    }

    private func write(_ text: String, _ file: String) throws {
        let folder = MetalFXUpscaling.folder(bottle: bottle, game: game)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: folder.appending(path: file))
    }

    private func text(_ step: StepResult) -> String {
        "scale \(step.scale.text)\r\nsize \(step.size)\r\noutput \(step.window)\r\nscreen \(step.screen)\r\nscene \(step.scene!)\r\n"
            + "fps \(step.fps)\r\nlow 41.5\r\nlongest 30.1\r\ngpu \(step.gpu)\r\npasses 78.00\r\nspread 0.3\r\nsteady 1\r\nseconds 30\r\n"
            + "window 60.1 78.00 16.41\r\nwindow 60.3 78.00 16.40\r\n"
    }

    func testALightGameStaysAtFullAfterOneStep() {
        let (chosen, tried) = decide { self.step($0, fps: 61, gpu: 14.2) }
        XCTAssertEqual(chosen, .full)
        XCTAssertEqual(tried, [.full])
    }

    func testAHeavyGameGetsTheHighestSmoothStepAndAHeavierOneALowerStep() {
        XCTAssertEqual(decide(gpuBound(55)).0, .half)
        XCTAssertEqual(decide(gpuBound(33)).0, RenderScale(2, 3))
        XCTAssertEqual(decide(gpuBound(27)).0, RenderScale(3, 4))
        XCTAssertEqual(decide(gpuBound(22.5)).0, RenderScale(5, 6))
    }

    func testEveryChoiceWasRunAndWasSmooth() {
        for full in stride(from: 10.0, through: 70, by: 0.5) {
            let play = gpuBound(full)
            let (chosen, tried) = decide(play)
            XCTAssertTrue(tried.contains(chosen), "\(full)")
            let smooth = RenderScale.steps.filter { play($0).fps >= 57 }
            if let highest = smooth.max() { XCTAssertEqual(chosen, highest, "\(full) ms at full, tried \(tried.map(\.text))") }
            XCTAssertLessThanOrEqual(tried.count, 5)
        }
    }

    func testAGameTheGPUDoesNotLimitKeepsItsResolution() {
        XCTAssertEqual(decide { self.step($0, fps: 40, gpu: 6) }.0, .full)
        XCTAssertEqual(decide { self.step($0, fps: $0 == .full ? 36 : 40, gpu: 6) }.0, RenderScale(5, 6))
    }

    func testAScreenWithAFewerRefreshesSetsTheTarget() {
        XCTAssertEqual(decide(refreshRate: 50) { self.step($0, fps: 49) }.0, .full)
        XCTAssertEqual(UpscalingRule.target(refreshRate: 120), 57)
        XCTAssertEqual(UpscalingRule.target(refreshRate: 50), 47.5)
        XCTAssertEqual(UpscalingRule.target(refreshRate: 0), 57)
    }

    func testAStepWhereTheGameKeptItsEarlierResolutionIsNeverChosen() {
        var lowest = 1.0
        let (chosen, tried) = decide { scale in
            lowest = min(lowest, scale.value)
            let drawn = RenderScale(Int(lowest * 12), 12)
            let gpu = 40 * (0.15 + 0.85 * lowest * lowest)
            return self.step(scale, fps: 1000 / gpu, gpu: min(gpu, 12), scene: drawn.size(of: self.screen.size))
        }
        XCTAssertEqual(chosen, tried.min(), "tried \(tried.map(\.text))")
    }

    private func play(engine: String = "testengine", most: Int = 12, _ game: (RenderScale) -> StepResult) -> MetalFXUpscaling.GameCalibration? {
        MetalFXUpscaling.startCalibration(self.game.id, screen: screen, context: .init(engine: engine, gpu: "testgpu"), defaults: defaults)
        for _ in 0..<most {
            guard let running = MetalFXUpscaling.running(self.game.id, defaults: defaults) else { break }
            if let done = MetalFXUpscaling.add(game(running.next), to: self.game.id, screens: [screen], defaults: defaults) { return done }
        }
        XCTFail("the calibration never ended")
        return nil
    }

    private func reason(_ done: MetalFXUpscaling.GameCalibration?) -> UpscalingRule.Reason? {
        guard let done, let chosen = done.chosen else { return nil }
        return UpscalingRule.reason(for: chosen, in: done.steps, steps: screen.steps, refreshRate: screen.refreshRate, known: done.known)
    }

    func testASecondCalibrationBelievesWhatItMeasuresNow() {
        func at(_ scale: RenderScale, full: Double, share: Double = 1) -> StepResult {
            let fps = min(60, full / (0.25 + 0.75 * scale.value * scale.value)), size = scale.size(of: screen.size)
            return step(scale, fps: fps, gpu: 1000 / fps, scene: PixelSize(Int(Double(size.width) * share), Int(Double(size.height) * share)))
        }
        XCTAssertEqual(play { at($0, full: 20) }?.chosen, .half)
        let heavy = play { at($0, full: 40, share: 0.5) }
        XCTAssertEqual(heavy?.steps.map(\.scale), play(engine: "other") { at($0, full: 40, share: 0.5) }?.steps.map(\.scale), "the same as without an earlier calibration")
        XCTAssertEqual(play { at($0, full: 45) }?.chosen, RenderScale(5, 6))
        let own = play { at($0, full: 58, share: 0.5) }
        XCTAssertEqual(own?.chosen, .full)
        XCTAssertEqual(own?.steps.count, 1)
        XCTAssertEqual(reason(own), .gameSetsItsScene)
        XCTAssertEqual(play { self.step($0, fps: 58, gpu: 17.2) }?.chosen, .full)
        XCTAssertNotEqual(play { self.step($0, fps: $0.isFull ? 53 : 60, gpu: $0.isFull ? 18.9 : 16.6) }?.chosen, .full, "53 fps is not smooth because it was 58 before")
        XCTAssertNotEqual(play { self.step($0, fps: $0.isFull ? 54 : 60, gpu: $0.isFull ? 18.5 : 16.6) }?.chosen, .full)
        for _ in 0..<2 {
            let new = play(engine: "newengine") { self.step($0, fps: $0.isFull ? 56.5 : 60, gpu: $0.isFull ? 17.7 : 16.6) }
            XCTAssertNotEqual(new?.chosen, .full)
            XCTAssertEqual(play(engine: "newerengine") { self.step($0, fps: 59, gpu: 16.9) }?.chosen, .full, "another engine has its own numbers")
        }
    }

    func testTheLimitAndTheChoiceTakeTheSameFrameRateOfTheLowestStep() {
        let first = play { self.step($0, fps: $0 == .half ? 56.2 : 20, gpu: $0 == .half ? 17.8 : 50) }
        XCTAssertEqual(first?.chosen, .half)
        XCTAssertEqual(reason(first), .lowestLimit)
        let second = play { self.step($0, fps: $0 == .half ? 57.3 : 20, gpu: $0 == .half ? 17.4 : 50) }
        XCTAssertEqual(second?.chosen, .half)
        XCTAssertEqual(reason(second), .lowestLimit)
        XCTAssertEqual(second?.limit ?? 0, 56.2 * 0.95, accuracy: 0.01)
    }

    func testAGameThatSavedItsLowerResolutionIsJudgedByThisRunAndTheReasonSaysWho() {
        let slow = [step(.full, fps: 18.2, gpu: 55), step(.half, fps: 60.3, gpu: 16.5)]
        XCTAssertEqual(calibrate(slow)?.chosen, .half)
        let saved = step(.full, fps: 62, gpu: 15.9, scene: PixelSize(1728, 1117))
        for _ in 0..<3 {
            let done = calibrate([saved])
            XCTAssertEqual(done?.chosen, .full)
            XCTAssertEqual(done?.ownScene, PixelSize(1728, 1117))
            XCTAssertEqual(reason(done), .gameSetsItsScene)
        }
    }

    func testEveryOrderOfResultsEndsWithAChoiceThatThisCalibrationMeasured() {
        var ended = 0
        let earlier: [[StepResult]] = [[], screen.steps.map { step($0, fps: 58, gpu: 17.2) }, screen.steps.map { step($0, fps: 56, gpu: 17.8) }]
        func go(_ results: [StepResult], known: [StepResult]) {
            switch UpscalingRule.next(results, steps: screen.steps, refreshRate: screen.refreshRate, known: known) {
            case .measure(let scale):
                XCTAssertFalse(results.contains { $0.scale == scale }, "\(scale.text) is measured twice")
                guard results.count < screen.steps.count else { return XCTFail("no end after \(results.map { "\($0.scale.text) \($0.fps)" })") }
                let size = scale.size(of: screen.size)
                for scene in [size, PixelSize(size.width / 2, size.height / 2), results.map(\.size).min { $0.width < $1.width } ?? size] {
                    for (fps, gpu) in [(60.0, 16.6), (57.5, 17.3), (56.5, 17.7), (30, 33), (30, 6)] { go(results + [step(scale, fps: fps, gpu: gpu, scene: scene)], known: known) }
                }
            case .choose(let scale):
                ended += 1
                let counts = results.indices.filter { !UpscalingRule.keptItsResolution($0, in: results) }.map { results[$0] }
                let limit = UpscalingRule.limit(results, steps: screen.steps, refreshRate: screen.refreshRate, known: known)
                let smooth = counts.filter { UpscalingRule.verdict($0, known: known) >= limit }.map(\.scale)
                if scale != smooth.max() ?? screen.steps[0] { XCTFail("\(scale.text) after \(results.map { "\($0.scale.text) \($0.fps)" })") }
                let reason = UpscalingRule.reason(for: scale, in: results, steps: screen.steps, refreshRate: screen.refreshRate, known: known)
                if (reason == .nothingSmooth) != smooth.isEmpty { XCTFail("\(reason) for \(scale.text)") }
                if reason == .nothingSmooth, counts.contains(where: { $0.scale == screen.steps[0] }) { XCTFail("nothing smooth though the lowest step sets the limit, \(results.map(\.fps))") }
                if reason == .full, scale != .full { XCTFail("not full") }
                if reason == .lowestLimit, !results.contains(where: { $0.scale == screen.steps[0] && UpscalingRule.verdict($0, known: known) < 57 }) { XCTFail("the lowest step reached 57 fps") }
                if reason == .estimated, let step = results.last(where: { $0.scale == scale }), let above = screen.steps.first(where: { $0 > scale }),
                   !UpscalingRule.isOutOfReach(above, from: step, limit: limit) { XCTFail("the next step was not ruled out") }
                if reason == .highest, !counts.contains(where: { $0.scale > scale && UpscalingRule.verdict($0, known: known) < limit }) { XCTFail("no higher step was slow") }
            }
        }
        for known in earlier { go([], known: known) }
        XCTAssertGreaterThan(ended, 1000)
    }

    func testCloseResultsKeepTheChoiceOfTheLastCalibration() {
        XCTAssertEqual(calibrate([step(.full, fps: 58.3, gpu: 17.1)])?.chosen, .full)
        for fps in [56.1, 56.9, 61] {
            let done = calibrate([step(.full, fps: fps, gpu: 1000 / fps)])
            XCTAssertEqual(done?.chosen, .full, "\(fps) fps is within 5% of 58.3")
            XCTAssertEqual(done?.steps.last?.fps, fps, "the number shown is the one of this run")
            XCTAssertEqual(done?.verdict(0), 58.3)
        }
        XCTAssertNil(calibrate([step(.full, fps: 45, gpu: 22)]), "45 fps is a real change and goes on to a lower step")
        XCTAssertEqual(MetalFXUpscaling.running(game.id, defaults: defaults)?.next, RenderScale(5, 6))
        XCTAssertNil(calibrate([step(.full, fps: 53, gpu: 18.9)], fresh: true), "without an earlier calibration 53 fps is not smooth")
    }

    func testASmallerMacScreenAndAScreenOfHalfTheDensityHaveTheirOwnSteps() {
        let plain = GameScreen(size: PixelSize(1920, 1080), refreshRate: 60)
        XCTAssertEqual(RenderScale(2, 3).size(of: plain.size), PixelSize(1280, 720))
        XCTAssertEqual(MetalFXUpscaling.tanninDefault(plain).scale, .full)
        XCTAssertEqual(MetalFXUpscaling.tanninDefault(screen).scale, .half)
        XCTAssertEqual(MetalFXUpscaling.tanninDefault(GameScreen(size: PixelSize(2560, 1440), refreshRate: 60)).scale, RenderScale(2, 3))
        let external = GameScreen(size: PixelSize(3840, 2160), refreshRate: 60, most: .half)
        XCTAssertEqual(external.ownSize, PixelSize(1920, 1080))
        XCTAssertEqual(external.steps.last, .half)
        XCTAssertEqual(external.steps.first, RenderScale(1, 4))
        XCTAssertEqual(MetalFXUpscaling.tanninDefault(external).scale, .half)
    }

    func testEachSettingSaysWhereItComesFromAndHandWins() {
        let id = game.id
        func now() -> MetalFXUpscaling.Setting { MetalFXUpscaling.setting(id, screen: screen, defaults: defaults) }
        XCTAssertEqual(now(), .init(scale: .half, source: .tannin))
        MetalFXUpscaling.save(.init(date: Date(), gpu: "testgpu", screen: screen, steps: [], limit: 17.5, chosen: RenderScale(2, 3), games: 0, before: now()), defaults: defaults)
        XCTAssertEqual(now(), .init(scale: RenderScale(2, 3), source: .mac))
        MetalFXUpscaling.setDefaultByHand(.full, defaults: defaults)
        XCTAssertEqual(now(), .init(scale: .full, source: .macByHand))
        calibrate([step(.full, fps: 20, gpu: 50), step(.half, fps: 61, gpu: 16.4)])
        XCTAssertEqual(now(), .init(scale: .half, source: .game))
        MetalFXUpscaling.setByHand(id, RenderScale(3, 4), defaults: defaults)
        XCTAssertEqual(now(), .init(scale: RenderScale(3, 4), source: .gameByHand))
        let done = calibrate([step(.full, fps: 61, gpu: 12)])
        XCTAssertEqual(now(), .init(scale: RenderScale(3, 4), source: .gameByHand), "a calibration does not replace a value set by hand")
        XCTAssertEqual(done?.before, .init(scale: RenderScale(3, 4), source: .gameByHand), "the calibration keeps the value from before")
        XCTAssertEqual(done?.chosen, .full)
        MetalFXUpscaling.setByHand(id, nil, defaults: defaults)
        XCTAssertEqual(now(), .init(scale: .full, source: .game), "and the calibrated value is there to go back to")
    }

    @discardableResult
    private func calibrate(_ steps: [StepResult], on screens: [GameScreen]? = nil, fresh: Bool = false) -> MetalFXUpscaling.GameCalibration? {
        if fresh { defaults.removeObject(forKey: MetalFXUpscaling.gamesKey) }
        MetalFXUpscaling.startCalibration(game.id, screen: screen, context: context, defaults: defaults)
        return steps.compactMap { MetalFXUpscaling.add($0, to: game.id, screens: screens ?? [screen], defaults: defaults) }.last
    }

    func testBeforeAndAfterAreRightAfterASecondCalibrationAndARestart() throws {
        let first = try XCTUnwrap(calibrate([step(.full, fps: 20, gpu: 50), step(.half, fps: 61, gpu: 16.4)]))
        XCTAssertEqual(first.before, .init(scale: .half, source: .tannin))
        XCTAssertEqual(first.chosen, .half)
        let second = try XCTUnwrap(calibrate([step(.full, fps: 61, gpu: 12)]))
        XCTAssertEqual(second.before, .init(scale: .half, source: .game))
        let again = try XCTUnwrap(UserDefaults(suiteName: suite))
        XCTAssertEqual(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: again), second)
    }

    func testAGameThatPicksItsOwnResolutionCannotBeCalibrated() {
        let own = StepResult(scale: .full, size: PixelSize(1600, 900), window: PixelSize(3456, 1944), screen: screen.size, fps: 77)
        let done = calibrate([own])
        XCTAssertEqual(done?.outcome, .notPossible(PixelSize(1600, 900)))
        func rules() -> String? { MetalFXUpscaling.environment([game], connected: [screen], defaults: defaults, supported: true)["WINE_COMPATDB"] }
        XCTAssertEqual(MetalFXUpscaling.setting(game.id, screen: screen, defaults: defaults), .init(scale: .full, source: .game))
        XCTAssertEqual(rules(), "exe=steam:10;dpi_aware=true;env=DXMT_METALFX_SPATIAL_SWAPCHAIN=auto", "a smaller screen would not offer the resolution the page names")
        MetalFXUpscaling.setByHand(game.id, .half, defaults: defaults)
        XCTAssertEqual(rules(), "exe=steam:10;dpi_aware=true;env=DXMT_METALFX_SPATIAL_SWAPCHAIN=auto;env=WINE_RENDER_SCALE=1/2")
        MetalFXUpscaling.setByHand(game.id, .full, defaults: defaults)
        XCTAssertNil(rules(), "full resolution by hand has no upscaler")
    }

    func testTheAdviceNeverNamesASizeTheEstimateDoesNotSupport() {
        func advice(_ scene: PixelSize, fps: Double, gpu: Double) -> ManualResolution {
            ManualResolution(step: StepResult(scale: .full, size: screen.size, window: screen.size, screen: screen.size, scene: scene, fps: fps, gpu: gpu), screen: screen)
        }
        let game = advice(PixelSize(1728, 1117), fps: 61.1, gpu: 14.26)
        XCTAssertNil(game.choose, "1440 lines are 1.66 times the pixels, about 21 ms, a frame has 17.5")
        XCTAssertEqual(game.higher, PixelSize(2228, 1440))
        XCTAssertEqual(game.higherFPS, 46.7, accuracy: 0.5)
        let light = advice(PixelSize(1728, 1117), fps: 110, gpu: 7.8)
        XCTAssertEqual(light.choose, PixelSize(2785, 1800))
        XCTAssertEqual(light.fps, 58.3, accuracy: 0.5)
        XCTAssertEqual(light.lower, PixelSize(2228, 1440))
        XCTAssertEqual(light.higher, PixelSize(3342, 2160))
        let heavy = advice(PixelSize(2228, 1440), fps: 40, gpu: 25)
        XCTAssertEqual(heavy.choose, PixelSize(1671, 1080))
        XCTAssertGreaterThanOrEqual(heavy.fps, 57)
        let processor = advice(PixelSize(1728, 1117), fps: 40, gpu: 6)
        XCTAssertNil(processor.choose)
        XCTAssertTrue(processor.gpuHasTime, "a lower resolution does not help a game the GPU does not hold back")
        for height in stride(from: 600, through: 2200, by: 100) {
            for gpu in stride(from: 4.0, through: 60, by: 4) {
                let now = PixelSize(Int(Double(height) * 3456 / 2234), height)
                let said = advice(now, fps: min(120, 1000 / gpu), gpu: gpu)
                guard let choose = said.choose else { continue }
                let estimate = gpu * (0.25 + 0.75 * choose.pixels / now.pixels)
                XCTAssertTrue(estimate <= 1000 / 57 || choose.height == 540, "\(choose) for \(gpu) ms at \(now)")
                XCTAssertEqual(said.fps, min(120, 1000 / estimate), accuracy: 0.1)
            }
        }
    }

    func testAnotherScreenHasItsOwnResult() {
        let external = GameScreen(size: PixelSize(2560, 1440), refreshRate: 60)
        calibrate([step(.full, fps: 61, gpu: 12)])
        XCTAssertNil(MetalFXUpscaling.calibration(game.id, screen: external, defaults: defaults))
        XCTAssertEqual(MetalFXUpscaling.setting(game.id, screen: external, defaults: defaults), .init(scale: RenderScale(2, 3), source: .tannin))
        let done = calibrate([step(.full, fps: 60, gpu: 12, on: external)], on: [screen, external])
        XCTAssertEqual(done?.screen, external, "the game drew on the other screen")
        XCTAssertEqual(MetalFXUpscaling.gameScreen(game.id, connected: [screen, external], defaults: defaults), external)
        XCTAssertEqual(MetalFXUpscaling.gameScreen(game.id, connected: [screen], defaults: defaults), screen, "without that screen the main one counts")
        XCTAssertEqual(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)?.chosen, .full)
    }

    func testAGameOnAScreenOfHalfTheDensityGoesOnAtThatScreensSize() throws {
        let external = GameScreen(size: PixelSize(3840, 2160), refreshRate: 60, most: .half)
        XCTAssertNil(calibrate([step(.full, fps: 16.7, gpu: 58.7, on: external)], on: [screen, external]), "twice the pixels of that screen are no step of it")
        let running = try XCTUnwrap(MetalFXUpscaling.running(game.id, defaults: defaults))
        XCTAssertTrue(running.moved)
        XCTAssertEqual(running.screen, external)
        XCTAssertEqual(running.next, .half)
        XCTAssertEqual(running.steps, [])
        let done = MetalFXUpscaling.add(step(.half, fps: 59, gpu: 16, on: external), to: game.id, screens: [screen, external], defaults: defaults)
        XCTAssertEqual(done?.chosen, .half)
    }

    func testTheStartOfAGameCarriesItsStep() {
        func rules() -> String? { MetalFXUpscaling.environment([game], connected: [screen], defaults: defaults, supported: true)["WINE_COMPATDB"] }
        XCTAssertEqual(rules(), "exe=steam:10;dpi_aware=true;env=DXMT_METALFX_SPATIAL_SWAPCHAIN=auto;env=WINE_RENDER_SCALE=1/2")
        MetalFXUpscaling.setByHand(game.id, .full, defaults: defaults)
        XCTAssertNil(rules())
        XCTAssertEqual(MetalFXUpscaling.environment([game], connected: [screen], defaults: defaults, supported: false), [:])
        MetalFXUpscaling.startCalibration(game.id, screen: screen, context: context, defaults: defaults)
        XCTAssertEqual(rules(), "exe=steam:10;dpi_aware=true;env=DXMT_METALFX_SPATIAL_SWAPCHAIN=auto;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\10;env=DXMT_METALFX_MEASURE_LIMIT=57.0")
        var slow = step(.full, fps: 20, gpu: 50)
        slow.passes = 78
        XCTAssertNil(MetalFXUpscaling.add(slow, to: game.id, screens: [screen], defaults: defaults))
        XCTAssertEqual(rules(), "exe=steam:10;dpi_aware=true;env=DXMT_METALFX_SPATIAL_SWAPCHAIN=auto;env=WINE_RENDER_SCALE=1/2;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\10;env=DXMT_METALFX_MEASURE_LIMIT=57.0;env=DXMT_METALFX_MEASURE_PASSES=78.0")
        XCTAssertTrue(MetalFXUpscaling.measures(game, environment: ["WINE_COMPATDB": rules()!]))
        XCTAssertFalse(MetalFXUpscaling.measures(.steam(1), environment: ["WINE_COMPATDB": rules()!]))
        XCTAssertEqual(MetalFXUpscaling.Game.program(id: "pin:a:b", pin: UUID(), file: "Test Name.exe")?.match, "Test Name.exe")
        XCTAssertNil(MetalFXUpscaling.Game.program(id: "pin:a:b", pin: UUID(), file: "testname.lnk"))
    }

    func testAMeasuredStepIsCollectedWithItsSamplesAndOnlyForTheStepThatWasAsked() throws {
        MetalFXUpscaling.startCalibration(game.id, screen: screen, context: context, defaults: defaults)
        func collect() -> MetalFXUpscaling.Collected { MetalFXUpscaling.collect(game, bottle: bottle, screens: [screen], defaults: defaults) }
        XCTAssertEqual(collect(), .none)
        try write(text(step(.half, fps: 60)), "game.exe.txt")
        XCTAssertEqual(collect(), .none, "a result of another step is thrown away")
        try write(text(step(.full, fps: 20, gpu: 50)), "steamwebhelper.exe.txt")
        XCTAssertEqual(collect(), .none, "Steam's own windows never count")
        try write(text(step(.full, fps: 20, gpu: 50)), "game.exe.txt")
        try write("1 20.0 78.00 50.00 51.0 1 1 1 3456x2234 3456x2234\r\n", "game.exe.samples")
        XCTAssertTrue(MetalFXUpscaling.hasResult(game, bottle: bottle), "until it is collected the page does not show the step before")
        guard case .step(let slow) = collect() else { return XCTFail("the step is kept") }
        XCTAssertFalse(MetalFXUpscaling.hasResult(game, bottle: bottle))
        XCTAssertEqual(slow.low, 41.5)
        XCTAssertEqual(slow.windows, [60.1, 60.3])
        XCTAssertEqual(slow.scene, screen.size)
        let samples = try String(contentsOfFile: XCTUnwrap(slow.samples), encoding: .utf8)
        XCTAssertEqual(MetalFXUpscaling.parseSamples(samples).first?.gpu, 50)
        XCTAssertEqual(MetalFXUpscaling.running(game.id, defaults: defaults)?.next, .half)
        try write(text(step(.half, fps: 60.5, gpu: 16.45)), "game.exe.txt")
        guard case .done(let done) = collect() else { return XCTFail("the calibration ends") }
        XCTAssertEqual(done.chosen, .half)
        XCTAssertEqual(done.steps.map(\.scale), [.full, .half])
        XCTAssertFalse(MetalFXUpscaling.isCalibrating(game.id, defaults: defaults))
    }

    func testAHeavierPlaceInTheSameSessionReplacesTheTitleScreen() throws {
        func collect() -> MetalFXUpscaling.Collected { MetalFXUpscaling.collect(game, bottle: bottle, screens: [screen], defaults: defaults) }
        MetalFXUpscaling.startCalibration(game.id, screen: screen, context: context, defaults: defaults)
        try write(text(step(.full, fps: 58, gpu: 8)), "game.exe.txt")
        guard case .done(let title) = collect() else { return XCTFail("the title screen is smooth") }
        XCTAssertEqual(title.chosen, .full)
        XCTAssertTrue(title.open)
        try write(text(step(.full, fps: 18.2, gpu: 55)), "game.exe.txt")
        guard case .step = collect() else { return XCTFail("the ship is heavier and opens the calibration again") }
        let running = try XCTUnwrap(MetalFXUpscaling.running(game.id, defaults: defaults))
        XCTAssertEqual(running.next, .half)
        XCTAssertEqual(running.steps.map(\.fps), [18.2], "the title screen is gone")
        XCTAssertEqual(running.before, title.before)
        XCTAssertNil(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults), "a result that was wrong is not kept")
        try write(text(step(.half, fps: 70, gpu: 14.2)), "game.exe.txt")
        guard case .done = collect() else { return XCTFail("smooth") }
        try write(text(step(.half, fps: 60.3, gpu: 16.5)), "game.exe.txt")
        guard case .done(let done) = collect() else { return XCTFail("still smooth in the heavier place") }
        XCTAssertEqual(done.steps.map(\.fps), [18.2, 60.3])
        MetalFXUpscaling.close(game.id, defaults: defaults)
        try write(text(step(.half, fps: 20, gpu: 50)), "game.exe.txt")
        XCTAssertEqual(collect(), .none, "after the game has quit nothing changes the result")
        XCTAssertEqual(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)?.steps.last?.fps, 60.3)
    }

    func testLaterPlayThatIsMuchHeavierIsReportedUntilTheNextCalibration() throws {
        func rules() -> String { MetalFXUpscaling.environment([game], connected: [screen], defaults: defaults, supported: true)["WINE_COMPATDB"] ?? "" }
        calibrate([step(.full, fps: 57.8, gpu: 17.3)])
        MetalFXUpscaling.close(game.id, defaults: defaults)
        XCTAssertTrue(rules().contains("env=DXMT_METALFX_MEASURE_KNOWN=57.8/17.30"), rules())
        XCTAssertFalse(MetalFXUpscaling.measures(game, environment: ["WINE_COMPATDB": rules()]), "normal play is not a calibration")
        try write("fps 18.2\r\ngpu 55.00\r\n", "game.exe.heavier")
        guard case .heavier(let load) = MetalFXUpscaling.collect(game, bottle: bottle, screens: [screen], defaults: defaults) else { return XCTFail("the note is read") }
        XCTAssertEqual(load, .init(fps: 18.2, gpu: 55))
        XCTAssertEqual(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)?.heavier, load)
        XCTAssertEqual(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)?.chosen, .full, "the choice stays until the person calibrates")
        calibrate([step(.full, fps: 18.2, gpu: 55), step(.half, fps: 60.3, gpu: 16.5)])
        XCTAssertNil(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)?.heavier)
        MetalFXUpscaling.setByHand(game.id, .full, defaults: defaults)
        XCTAssertFalse(rules().contains("KNOWN"), "a value set by hand has no calibration to compare with")
    }

    func testALateResultAfterStopIsNotKept() throws {
        MetalFXUpscaling.startCalibration(game.id, screen: screen, context: context, defaults: defaults)
        try write("phase steady\r\n", "game.exe.state")
        MetalFXUpscaling.requestStop(game, bottle: bottle)
        MetalFXUpscaling.stopCalibration(game.id, defaults: defaults)
        XCTAssertTrue(FileManager.default.fileExists(atPath: MetalFXUpscaling.folder(bottle: bottle, game: game).appending(path: "game.exe.stop").path))
        try write(text(step(.full, fps: 60)), "game.exe.txt")
        XCTAssertEqual(MetalFXUpscaling.collect(game, bottle: bottle, screens: [screen], defaults: defaults), .none)
        XCTAssertNil(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults))
    }

    func testDXMTsStatusIsRead() throws {
        try write("phase measure\r\npaused 0\r\nwait 60 60\r\nsteady 20 20\r\nwindow 1 3\r\nsecond 5 10\r\nnow 59.4\r\nscale 2/3\r\nsize 2304x1489\r\nwindow 60.1 78.00 16.41\r\n", "game.exe.state")
        let status = try XCTUnwrap(MetalFXUpscaling.status(game, bottle: bottle))
        XCTAssertEqual(status.phase, .measure)
        XCTAssertEqual(status.window, .init(1, 3))
        XCTAssertEqual(status.fps, 59.4)
        XCTAssertEqual(status.size, PixelSize(2304, 1489))
        XCTAssertEqual(status.progress, 0.8, accuracy: 0.001)
        XCTAssertTrue(MetalFXUpscaling.status(game, bottle: bottle, now: Date().addingTimeInterval(5))?.paused == true)
        XCTAssertTrue(MetalFXUpscaling.measureNow(game, bottle: bottle))
        XCTAssertTrue(MetalFXUpscaling.measureRequested(game, bottle: bottle))
    }

    func testTheMacTakesTheHighestStepInTimeAndItsGamesWhenThereAreEnough() {
        let steps = zip(RenderScale.steps, [9.0, 13, 16, 19, 26]).map { MetalFXUpscaling.MacCalibration.Step(scale: $0, draw: $1, upscale: 1) }
        XCTAssertEqual(MetalFXUpscaling.chooseForMac(steps, limit: 17.5, games: []), RenderScale(3, 4))
        XCTAssertEqual(MetalFXUpscaling.chooseForMac(steps, limit: 5, games: []), .half)
        XCTAssertEqual(MetalFXUpscaling.chooseForMac(steps, limit: 17.5, games: [.half]), RenderScale(3, 4), "one game says too little")
        XCTAssertEqual(MetalFXUpscaling.chooseForMac(steps, limit: 17.5, games: [.half, .half, .full]), .half)
    }

    func testOnlyGamesWhoseLoadGrowsWithTheResolutionImproveTheDefault() {
        calibrate([step(.full, fps: 20, gpu: 50), step(.half, fps: 60.5, gpu: 16.45)])
        XCTAssertEqual(MetalFXUpscaling.gameChoices(screen, gpu: "testgpu", defaults: defaults), [.half])
        XCTAssertEqual(MetalFXUpscaling.gameChoices(screen, gpu: "othergpu", defaults: defaults), [])
        defaults.removeObject(forKey: MetalFXUpscaling.gamesKey)
        calibrate([step(.full, fps: 61, gpu: 14, scene: PixelSize(1728, 1117))])
        XCTAssertEqual(MetalFXUpscaling.gameChoices(screen, gpu: "testgpu", defaults: defaults), [])
        XCTAssertEqual(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)?.ownScene, PixelSize(1728, 1117))
    }

    func testTheSettingsOfTheOldVersionAreKept() {
        defaults.set(["steam:1": true, "steam:2": false], forKey: "metalFXOverrides")
        defaults.set(["milliseconds": 0.5, "refreshRate": 120], forKey: "metalFXMacMeasurement")
        defaults.set(true, forKey: "metalFXUpscaling")
        MetalFXUpscaling.migrate(defaults: defaults)
        XCTAssertEqual(MetalFXUpscaling.handScale("steam:1", defaults: defaults), .half)
        XCTAssertEqual(MetalFXUpscaling.handScale("steam:2", defaults: defaults), .full)
        XCTAssertNil(defaults.string(forKey: MetalFXUpscaling.defaultHandKey), "the old measurement had set it, nobody by hand")
        XCTAssertNil(defaults.object(forKey: "metalFXUpscaling"))
    }

    func testOnlyAnEngineWhoseDXMTMeasuresGetsTheControls() throws {
        let dll = bottle.appending(path: "lib/wine/dxgi/dxmt/x86_64-windows/d3d11.dll")
        try FileManager.default.createDirectory(at: dll.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("DXMT_METALFX_MEASURE_KEEP".utf8).write(to: dll)
        XCTAssertFalse(MetalFXUpscaling.engineSupports(engineDir: bottle), "an older engine only compared on and off")
        XCTAssertTrue(MetalFXUpscaling.engineUpscalesTheEarlierWay(engineDir: bottle))
        try FileManager.default.removeItem(at: dll)
        try Data("xx DXMT_METALFX_MEASURE_LIMIT xx".utf8).write(to: dll)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(9)], ofItemAtPath: dll.path)
        XCTAssertTrue(MetalFXUpscaling.engineSupports(engineDir: bottle))
        XCTAssertFalse(MetalFXUpscaling.engineUpscalesTheEarlierWay(engineDir: bottle))
    }

    func testTheMacsOwnTestSceneOnThisGPU() throws {
        guard ProcessInfo.processInfo.environment["TANNIN_GPU_TEST"] != nil else { throw XCTSkip("set TANNIN_GPU_TEST to load the GPU") }
        let runs = try (0..<2).map { _ in
            try XCTUnwrap(MacLoad.calibrate(screen: screen, games: [], before: .init(scale: .half, source: .tannin), progress: { _ in }))
        }
        for run in runs {
            print("load: " + run.steps.map { String(format: "%@ %.2f+%.2f", $0.scale.text, $0.draw, $0.upscale) }.joined(separator: ", ") + " -> \(run.chosen.text)")
        }
        XCTAssertEqual(runs[0].chosen, runs[1].chosen)
        XCTAssertGreaterThan(runs[0].steps.last!.draw, runs[0].steps.first!.draw * 2)
    }
}
