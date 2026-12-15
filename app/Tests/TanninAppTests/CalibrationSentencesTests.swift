import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationSentencesTests: XCTestCase {
    private typealias Play = (RenderScale) -> (fps: Double, gpu: Double, size: PixelSize?, scene: PixelSize?)
    private let here = MetalFXUpscaling.Context(engine: "testengine", gpu: "testgpu")

    private func values(_ key: String, in line: String) -> [String]? {
        let pattern = "(?:^|\\. )" + NSRegularExpression.escapedPattern(for: T(key)).replacingOccurrences(of: "%@", with: "(.+?)").replacingOccurrences(of: "%d", with: "(\\d+)")
            .replacingOccurrences(of: "%%", with: "%") + "(?: .*)?$"
        guard let regex = try? NSRegularExpression(pattern: pattern), let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else { return nil }
        return (1..<match.numberOfRanges).compactMap { Range(match.range(at: $0), in: line).map { String(line[$0]) } }
    }

    private func games(_ screen: GameScreen) -> [(String, Play)] {
        func loaded(_ full: Double, _ scale: RenderScale) -> Double { min(60, full / (0.25 + 0.75 * scale.value * scale.value)) }
        func part(_ scale: RenderScale, _ share: Double) -> PixelSize { let size = scale.size(of: screen.size); return PixelSize(Int(Double(size.width) * share), Int(Double(size.height) * share)) }
        var all: [(String, Play)] = []
        for full in [15.0, 20, 30, 40, 45, 50, 56, 58, 90] {
            all.append(("follows, \(full)", { (loaded(full, $0), 1000 / loaded(full, $0), nil, nil) }))
            all.append(("own upscaler, \(full)", { (loaded(full, $0), 1000 / loaded(full, $0), nil, part($0, 0.5)) }))
            all.append(("no more than 59, \(full)", { (min(59, loaded(full, $0)), 1000 / loaded(full, $0), nil, nil) }))
        }
        for (fps, gpu) in [(25.0, 8.0), (25, 38), (40, 8), (40, 24), (56, 17.5), (58, 9), (60, 9)] {
            all.append(("same rate everywhere, \(fps) \(gpu)", { _ in (fps, gpu, nil, nil) }))
            all.append(("fixed scene, \(fps) \(gpu)", { _ in (fps, gpu, nil, PixelSize(screen.size.width / 2, screen.size.height / 2)) }))
            for size in [PixelSize(1280, 720), PixelSize(screen.size.width, screen.size.height * 9 / 10)] { all.append(("own size \(size), \(fps) \(gpu)", { _ in (fps, gpu, size, size) })) }
        }
        var lowest = 1.0
        all.append(("keeps the lowest scene", { scale in
            if scale == screen.most { lowest = 1 }
            lowest = min(lowest, scale.value)
            let drawn = PixelSize(Int(Double(screen.size.width) * lowest), Int(Double(screen.size.height) * lowest)), fps = loaded(22, RenderScale(Int(lowest * 12), 12))
            return (fps, 1000 / fps, nil, drawn)
        }))
        return all
    }

    @MainActor
    func testEverySentenceOfEveryStateFitsItsNumbers() throws {
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"] ?? "tannin-tests")-sentences-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let other = GameScreen(size: PixelSize(2560, 1440), refreshRate: 60)
        var states = 0, wrong: [String: String] = [:]
        for screen in [GameScreen(size: PixelSize(3456, 2234), refreshRate: 120), GameScreen(size: PixelSize(1920, 1080), refreshRate: 50),
                       GameScreen(size: PixelSize(3840, 2160), refreshRate: 60, most: .half)] {
            let target = UpscalingRule.target(refreshRate: screen.refreshRate)
            for (number, (name, play)) in games(screen).enumerated() {
                let id = "steam:\(number)", game = MetalFXUpscaling.Game.steam(number)
                for round in 0..<2 {
                    MetalFXUpscaling.startCalibration(id, screen: screen, context: here, defaults: defaults)
                    while let running = MetalFXUpscaling.running(id, defaults: defaults) {
                        let drawn = play(running.next), size = drawn.size ?? running.next.size(of: screen.size), shift = round == 0 ? 1 : 0.98
                        MetalFXUpscaling.add(StepResult(scale: running.next, size: size, window: screen.size, screen: screen.size, scene: drawn.scene ?? size, fps: drawn.fps * shift, low: drawn.fps * 0.7,
                                                        gpu: drawn.gpu / shift, passes: 20), to: id, screens: [screen], defaults: defaults)
                        guard let next = MetalFXUpscaling.running(id, defaults: defaults), let last = next.steps.last else { break }
                        let text = CalibrationStatusView.nextText(next, running: true)
                        func bad(_ rule: String) { wrong["\(rule) (next)"] = wrong["\(rule) (next)"] ?? "\(name) on \(screen.size): \(text)" }
                        let kept = UpscalingRule.keptItsResolution(next.steps.count - 1, in: next.steps)
                        if let found = values("game.metalFX.next", in: text), !kept {
                            if found[0] != UpscalingText.fps(last.fps) || found[1] != UpscalingText.size(last.size) { bad("a rate stands beside another resolution") }
                        }
                        if kept != (values("game.metalFX.next.kept", in: text) != nil) { bad("a step that does not count is told as one that does") }
                    }
                    let done = try XCTUnwrap(MetalFXUpscaling.calibration(id, screen: screen, defaults: defaults))
                    for hand in [nil, "default", RenderScale.half.text, RenderScale(2, 3).text, RenderScale.full.text] as [String?] {
                        if hand == "default" { MetalFXUpscaling.setToDefault(id, defaults: defaults) } else { MetalFXUpscaling.setByHand(id, hand.flatMap(RenderScale.init), defaults: defaults) }
                        let now = MetalFXUpscaling.setting(id, screen: screen, defaults: defaults)
                        let rule = MetalFXUpscaling.environment([game], connected: [screen], defaults: defaults, supported: true)[MetalFXUpscaling.compatdbVariable] ?? ""
                        for context in [here, .init(engine: "newengine", gpu: "testgpu"), .init(engine: "testengine", gpu: "newgpu")] where hand == nil || context == here {
                            states += 1
                            check(UpscalingSwitch.lines(now, calibration: done, screen: screen, context: context, others: false), now: now, done: done, context: context, rule: rule, target: target) { rule, lines in
                                wrong[rule] = wrong[rule] ?? "\(name) on \(screen.size), by hand \(hand ?? "no"): \(lines)"
                            }
                        }
                        let on = UpscalingAdvanced.inUse(upscaling: true, now: now, upscales: done.upscales(now), inGame: done.gamesOwnSize, screen: screen) == T("metalFX.advanced.on")
                        let sets = rule.contains("\(MetalFXUpscaling.variable)=auto") && (now.scale < screen.most || (done.gamesOwnSize?.pixels ?? .infinity) < screen.ownSize.pixels)
                        if on != sets { wrong["the switch differs from what the next start does"] = wrong["the switch differs from what the next start does"] ?? "\(name) on \(screen.size), by hand \(hand ?? "no"), \(rule)" }
                        let used = UpscalingAdvanced.inUse(upscaling: false, now: now, upscales: nil, inGame: done.gamesOwnSize, screen: screen)
                        if let own = done.gamesOwnSize, !used.hasPrefix(UpscalingText.size(own)) { wrong["in use names a resolution the game doesn't draw"] = "\(name): \(used)" }
                    }
                    MetalFXUpscaling.setByHand(id, nil, defaults: defaults)
                    checkDetails(done, target: target) { rule, text in wrong["\(rule) (details)"] = wrong["\(rule) (details)"] ?? "\(name) on \(screen.size), round \(round + 1): \(text)" }
                    let away = UpscalingSwitch.lines(MetalFXUpscaling.setting(id, screen: other, defaults: defaults), calibration: nil, screen: other, context: here, others: true)
                    if away.contains(where: { values("game.metalFX.from.game", in: $0) != nil }) { wrong["another screen's calibration is told as this one's"] = "\(away)" }
                }
                defaults.removeObject(forKey: MetalFXUpscaling.gamesKey)
                defaults.removeObject(forKey: MetalFXUpscaling.gameHandKey)
            }
        }
        XCTAssertGreaterThan(states, 2000)
        for (rule, example) in wrong.sorted(by: { $0.key < $1.key }) { XCTFail("\(rule): \(example)") }
    }

    @MainActor
    private func check(_ lines: [String], now: MetalFXUpscaling.Setting, done: MetalFXUpscaling.GameCalibration, context: MetalFXUpscaling.Context, rule: String, target: Double,
                       _ bad: (String, [String]) -> Void) {
        func all(_ key: String) -> [[String]] { lines.compactMap { values(key, in: $0) } }
        let used = all("game.metalFX.use.upscaled").map { $0[0] } + all("game.metalFX.use.full").map { $0[0] } + all("game.metalFX.manual.why").map { $0[0] }
        if Set(used.map { $0.hasSuffix(".") ? String($0.dropLast()) : $0 }).count != 1 { bad("more or less than one resolution in use", lines) }
        let rates = lines.compactMap { values("game.metalFX.from.game", in: $0) ?? values("game.metalFX.manual.measured", in: $0) }
        for rate in rates {
            let step = done.steps.last { UpscalingText.fps($0.fps) == rate[0] && $0.scale == (done.chosen ?? $0.scale) }
            if now.source != .game || step == nil || step?.scale != now.scale && done.chosen != nil { bad("the rate was not measured at the resolution in use", lines) }
        }
        let upscaled = all("game.metalFX.use.upscaled") + all("game.metalFX.manual.upscales")
        if !upscaled.isEmpty, !rule.contains("\(MetalFXUpscaling.variable)=auto") { bad("upscaling is told and not set", lines) }
        if let full = all("game.metalFX.use.full").first, now.scale != done.screen.most { bad("full resolution is told and not set \(full)", lines) }
        for size in upscaled where size[0] == size[1] { bad("upscaled to its own size", lines) }
        if !all("game.metalFX.manual.title").isEmpty, done.chosen != nil { bad("not possible stands above a result", lines) }
        if !all("game.metalFX.manual.keep").isEmpty, let step = done.decisive, step.fps < target, !ManualResolution(step: step, screen: done.screen).gpuHasTime { bad("no change needed for a game that is not smooth", lines) }
        if !all("game.metalFX.calibratedOther").isEmpty, now.source == .game { bad("another choice is told though it is in use", lines) }
        if (context.engine != done.context.engine) != !all("game.metalFX.changed.engine").isEmpty, context.gpu == done.context.gpu { bad("the changed engine is not told", lines) }
        if (context.gpu != done.context.gpu) != !all("game.metalFX.changed.gpu").isEmpty { bad("the other Mac is not told", lines) }
        for step in done.steps.enumerated() where UpscalingRule.keptItsResolution(step.offset, in: done.steps) {
            if step.element.scale == done.chosen { bad("a step that does not count was chosen", lines) }
        }
    }

    @MainActor
    private func checkDetails(_ done: MetalFXUpscaling.GameCalibration, target: Double, _ bad: (String, String) -> Void) {
        let sections = UpscalingDetailsSheet.sections(done)
        let why = sections[2].rows.first { $0.0 == T("metalFX.details.why") }?.1 ?? ""
        let chosen = done.chosen.flatMap(done.step)
        let rate = chosen.map { UpscalingRule.verdict($0, known: done.known) } ?? 0
        for key in ["metalFX.details.why.full", "metalFX.details.why.highest", "metalFX.details.why.estimated", "metalFX.details.why.kept", "metalFX.details.why.scene"] where values(key, in: why) != nil {
            if rate < target || rate < done.limit || done.limit < target { bad("smooth at \(rate) fps with a limit of \(done.limit)", why) }
        }
        if let found = values("metalFX.details.why.lowest", in: why) {
            let lowest = done.steps.last { $0.scale == done.screen.steps[0] }.map { UpscalingRule.verdict($0, known: done.known) } ?? 1000
            if lowest >= target || found[0] != UpscalingText.fps(target) { bad("the lowest resolution has \(lowest) fps", why) }
        }
        if values("metalFX.details.why.full", in: why) != nil, done.chosen != done.screen.most { bad("full resolution is told and not chosen", why) }
        if values("metalFX.details.why.manual", in: why) != nil, done.gamesOwnSize == nil { bad("the game's own resolution is told and it has none", why) }
        if let found = values("game.metalFX.manual.scene", in: why), found[0] != chosen?.scene.map({ UpscalingText.size($0) + "." }), found[0] != chosen?.scene.map(UpscalingText.size) { bad("another scene than the chosen step's", why) }
        let shown = sections[0].rows.first { $0.0 == T("metalFX.details.target") }?.1
        if shown != nil, done.limit < target { bad("smooth from \(done.limit)", shown ?? "") }
        for (index, step) in done.steps.enumerated() {
            let row = sections[1].rows[index], kept = UpscalingRule.keptItsResolution(index, in: done.steps)
            if !row.0.contains(UpscalingText.size(step.size)) || !row.1.contains(UpscalingText.fps(step.fps)) { bad("a rate stands beside another resolution", "\(row)") }
            if kept != (row.0 == T("metalFX.details.asked", UpscalingText.size(step.size))) { bad("a step that does not count is told as one that does", "\(row)") }
            let verdict = UpscalingRule.verdict(step, known: done.known)
            let texts = CalibrationStepRow.texts(step, limit: done.limit, kept: kept, verdict: verdict, target: target)
            if texts.contains(T("game.metalFX.check.smooth")), kept || verdict < target || verdict < done.limit { bad("smooth at \(verdict) fps", "\(texts)") }
            if texts.contains(T("game.metalFX.check.slow")), verdict >= target { bad("not smooth at \(verdict) fps", "\(texts)") }
        }
    }
}
