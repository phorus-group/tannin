import Foundation

public enum UpscalingRule {
    public static let targetFrameRate = 60.0
    public static let keep = 0.95

    public enum Next: Equatable, Sendable {
        case measure(RenderScale)
        case choose(RenderScale)
    }

    public static func target(refreshRate: Int) -> Double {
        min(targetFrameRate, refreshRate > 0 ? Double(refreshRate) : targetFrameRate) * keep
    }

    public static func limit(_ results: [StepResult], steps: [RenderScale], refreshRate: Int, known: [StepResult] = []) -> Double {
        let target = target(refreshRate: refreshRate)
        guard let lowest = steps.first, let fps = results.last(where: { $0.scale == lowest }).map({ verdict($0, known: known) }) else { return target }
        return fps >= target ? target : fps * keep
    }

    public static func verdict(_ step: StepResult, known: [StepResult]) -> Double {
        known.first { $0.scale == step.scale && step.isClose(to: $0) }?.fps ?? step.fps
    }

    public static func keptItsResolution(_ index: Int, in results: [StepResult]) -> Bool {
        guard let share = results[index].sceneShare else { return false }
        return results[..<index].contains { $0.scale < results[index].scale && ($0.sceneShare ?? 0) > share * 1.1 }
    }

    public static func next(_ results: [StepResult], steps: [RenderScale], refreshRate: Int, known: [StepResult] = []) -> Next {
        guard let highest = steps.last, let lowest = steps.first else { return .choose(.full) }
        func fps(_ step: StepResult) -> Double { verdict(step, known: known) }
        let kept = Set(results.indices.filter { keptItsResolution($0, in: results) }.map { results[$0].scale })
        let measured = Dictionary(results.filter { !kept.contains($0.scale) }.map { ($0.scale, $0) }) { $1 }
        guard !results.isEmpty else { return .measure(highest) }
        guard !measured.isEmpty else { return .choose(lowest) }
        let tried = Set(results.map(\.scale))
        let limit = limit(results, steps: steps, refreshRate: refreshRate, known: known)
        guard let smooth = measured.values.filter({ fps($0) >= limit }).map(\.scale).max() else {
            let below = steps.filter { $0 < measured.keys.min()! && !tried.contains($0) }
            guard let from = measured.values.min(by: { $0.scale < $1.scale }), !below.isEmpty else { return .choose(lowest) }
            return .measure(below.last { estimate(from, at: $0) <= 1000 / limit } ?? below[0])
        }
        let slow = measured.values.filter { fps($0) < limit && $0.scale > smooth }.map(\.scale).min()
        guard kept.isEmpty, let best = measured[smooth] else { return .choose(smooth) }
        let open = steps.filter { $0 > smooth && !tried.contains($0) && (slow == nil || $0 < slow!) && !isOutOfReach($0, from: best, limit: limit) }
        return open.isEmpty ? .choose(smooth) : .measure(open[open.count / 2])
    }

    public enum Reason: Hashable, Sendable { case full, highest, estimated, gameKeptItsResolution, gameSetsItsScene, lowestLimit, nothingSmooth }

    public static func reason(for scale: RenderScale, in results: [StepResult], steps: [RenderScale], refreshRate: Int, known: [StepResult] = []) -> Reason {
        let limit = limit(results, steps: steps, refreshRate: refreshRate, known: known)
        guard let index = results.lastIndex(where: { $0.scale == scale }), !keptItsResolution(index, in: results),
              verdict(results[index], known: known) >= limit else { return .nothingSmooth }
        if results[index].ownScene != nil { return .gameSetsItsScene }
        if limit < target(refreshRate: refreshRate) { return .lowestLimit }
        guard let above = steps.first(where: { $0 > scale }) else { return .full }
        if results.indices.contains(where: { keptItsResolution($0, in: results) }) { return .gameKeptItsResolution }
        return results.contains { $0.scale == above } ? .highest : .estimated
    }

    public static func isOutOfReach(_ scale: RenderScale, from step: StepResult, limit: Double) -> Bool {
        guard step.gpu >= 0.9 * 1000 / max(step.fps, 1) else { return false }
        return step.gpu * (0.5 + 0.5 * pow(scale.value / step.scale.value, 2)) > 1.1 * 1000 / limit
    }

    static func estimate(_ step: StepResult, at scale: RenderScale) -> Double {
        let busy = max(step.gpu, 1000 / max(step.fps, 1))
        return busy * (0.25 + 0.75 * pow(scale.value / step.scale.value, 2))
    }
}

public struct StepResult: Hashable, Codable, Sendable {
    public var scale: RenderScale
    public var size: PixelSize
    public var window: PixelSize
    public var screen: PixelSize
    public var scene: PixelSize?
    public var fps: Double
    public var low: Double
    public var longest: Double
    public var gpu: Double
    public var passes: Double
    public var spread: Double
    public var steady: Bool
    public var seconds: Int
    public var windows: [Double]
    public var samples: String?

    public init(scale: RenderScale, size: PixelSize, window: PixelSize, screen: PixelSize, scene: PixelSize? = nil, fps: Double, low: Double = 0, longest: Double = 0,
                gpu: Double = 0, passes: Double = 0, spread: Double = 0, steady: Bool = true, seconds: Int = 30, windows: [Double] = [],
                samples: String? = nil) {
        self.scale = scale; self.size = size; self.window = window; self.screen = screen; self.scene = scene; self.fps = fps; self.low = low
        self.longest = longest; self.gpu = gpu; self.passes = passes; self.spread = spread; self.steady = steady
        self.seconds = seconds; self.windows = windows; self.samples = samples
    }

    public init?(text: String) {
        let fields = MetalFXUpscaling.fields(text)
        func number(_ key: String) -> Double { fields[key].flatMap(Double.init) ?? 0 }
        guard let scale = fields["scale"].flatMap(RenderScale.init), let size = fields["size"].flatMap(PixelSize.init),
              let window = fields["output"].flatMap(PixelSize.init), let screen = fields["screen"].flatMap(PixelSize.init),
              let fps = fields["fps"].flatMap(Double.init), fps > 0 else { return nil }
        self.init(scale: scale, size: size, window: window, screen: screen,
                  scene: fields["scene"].flatMap(PixelSize.init).flatMap { $0.width > 0 ? $0 : nil }, fps: fps, low: number("low"), longest: number("longest"),
                  gpu: number("gpu"), passes: number("passes"), spread: number("spread"), steady: fields["steady"] != "0",
                  seconds: Int(number("seconds")),
                  windows: text.split(whereSeparator: \.isNewline).compactMap { line in
                      let parts = line.split(separator: " ")
                      return parts.first == "window" && parts.count > 1 ? Double(parts[1]) : nil
                  })
    }

    public var sceneShare: Double? { scene.flatMap { size.width > 0 ? Double($0.width) / Double(size.width) : nil } }

    public func isClose(to other: StepResult) -> Bool {
        func near(_ now: Double, _ before: Double, _ part: Double) -> Bool { abs(now - before) <= part * before }
        return near(sceneShare ?? 1, other.sceneShare ?? 1, 0.02) && near(fps, other.fps, 0.05) && near(gpu, other.gpu, 0.05) && near(passes, other.passes, 0.05)
    }

    public var ownScene: PixelSize? { sceneShare.flatMap { $0 < 0.9 || $0 > 1.1 ? scene : nil } }

    public var followed: Bool {
        guard window.width > 0 else { return false }
        return abs(Double(size.width) / Double(window.width) - scale.value) <= 0.012
    }
}

public struct ManualResolution: Hashable, Codable, Sendable {
    public static let heights = [540, 720, 900, 1080, 1440, 1800, 2160, 2880]
    public var now: PixelSize
    public var choose: PixelSize?
    public var fps = 0.0
    public var lower: PixelSize?
    public var higher: PixelSize?
    public var higherFPS = 0.0
    public var gpuHasTime = false

    public init(step: StepResult, screen: GameScreen) {
        let own = screen.ownSize, target = UpscalingRule.target(refreshRate: screen.refreshRate)
        let now = step.scene ?? step.size
        self.now = now
        let shape = Double(own.width) / Double(max(own.height, 1))
        let most = screen.refreshRate > 0 ? Double(screen.refreshRate) : UpscalingRule.targetFrameRate
        func estimate(_ size: PixelSize) -> Double {
            min(most, 1000 / max(step.gpu * (0.25 + 0.75 * size.pixels / max(now.pixels, 1)), 0.001))
        }
        let sizes = Self.heights.filter { $0 < own.height - 40 }.map { PixelSize(Int((Double($0) * shape).rounded()), $0) } + [own]
        func isLarger(_ size: PixelSize) -> Bool { size.pixels > now.pixels * 1.2 }
        gpuHasTime = step.fps < target && (step.gpu < 0.7 * 1000 / max(step.fps, 1) || estimate(now) >= target)
        if !gpuHasTime {
            let best = sizes.last { estimate($0) >= target }
            if let best, isLarger(best) { choose = best }
            else if estimate(now) < target { choose = best ?? sizes.first }
        }
        let start = choose ?? now
        fps = choose.map(estimate) ?? step.fps
        lower = sizes.last { $0.pixels < start.pixels * 0.9 }
        higher = sizes.first { $0.pixels > start.pixels * 1.1 }
        higherFPS = higher.map(estimate) ?? 0
    }
}
