import Foundation
import os
import Metal
import MetalFX

public enum MetalFXUpscaling {
    public static let gameHandKey = "upscalingByHand"
    public static let defaultHandKey = "upscalingDefaultByHand"
    static let followsDefault = "default"
    public static let gamesKey = "upscalingGames"
    public static let macKey = "upscalingMac"
    public static let runningKey = "upscalingCalibrations"
    public static let screensKey = "upscalingGameScreens"
    public static let variable = "DXMT_METALFX_SPATIAL_SWAPCHAIN"
    public static let scaleVariable = "WINE_RENDER_SCALE"
    public static let measureVariable = "DXMT_METALFX_MEASURE"
    public static let limitVariable = "DXMT_METALFX_MEASURE_LIMIT"
    public static let knownVariable = "DXMT_METALFX_MEASURE_KNOWN"
    public static let passesVariable = "DXMT_METALFX_MEASURE_PASSES"
    public static let compatdbVariable = "WINE_COMPATDB"
    public static let logicalModeVariable = "WINE_LOGICAL_MODE"
    static let earlierVariable = "DXMT_METALFX_MEASURE_KEEP"
    public static let measureRoot = "C:\\tannin\\metalfx"
    static let steamPrograms: Set<String> = ["steam.exe", "steamwebhelper.exe", "steamservice.exe"]

    public struct Game: Hashable, Sendable {
        public var id: String
        public var match: String
        public var folder: String
        public init(id: String, match: String, folder: String) { self.id = id; self.match = match; self.folder = folder }
        public static func steam(_ appid: Int) -> Game {
            Game(id: PlayLink.Target.steam(appid: appid).libraryID, match: "steam:\(appid)", folder: String(appid))
        }
        public static func program(id: String, pin: UUID, file: String) -> Game? {
            file.lowercased().hasSuffix(".exe") && !file.contains(";") ? Game(id: id, match: file, folder: pin.uuidString) : nil
        }
    }

    public enum Source: String, Codable, Sendable { case tannin, mac, macByHand, game, gameByHand }

    public struct Setting: Hashable, Codable, Sendable {
        public var scale: RenderScale
        public var source: Source
        public init(scale: RenderScale, source: Source) { self.scale = scale; self.source = source }
        public var upscales: Bool { !scale.isFull }
    }

    public struct Context: Hashable, Codable, Sendable {
        public var engine: String
        public var gpu: String
        public init(engine: String, gpu: String) { self.engine = engine; self.gpu = gpu }
    }

    public struct Load: Hashable, Codable, Sendable {
        public var fps: Double
        public var gpu: Double
        public init(fps: Double, gpu: Double) { self.fps = fps; self.gpu = gpu }
    }

    public enum Outcome: Hashable, Codable, Sendable {
        case chosen(RenderScale)
        case notPossible(PixelSize)
    }

    public struct GameCalibration: Hashable, Codable, Sendable {
        public var date: Date
        public var context: Context
        public var screen: GameScreen
        public var steps: [StepResult]
        public var limit: Double
        public var outcome: Outcome
        public var before: Setting
        public var known: [StepResult]
        public var open = false
        public var heavier: Load?
        public init(date: Date, context: Context, screen: GameScreen, steps: [StepResult], limit: Double, outcome: Outcome, before: Setting,
                    known: [StepResult] = []) {
            self.date = date; self.context = context; self.screen = screen; self.steps = steps; self.limit = limit
            self.outcome = outcome; self.before = before; self.known = known
        }
        public var evidence: [StepResult] {
            steps.map { step in known.first { $0.scale == step.scale && step.isClose(to: $0) } ?? step }
        }
        public func verdict(_ index: Int) -> Double { UpscalingRule.verdict(steps[index], known: known) }
        public var chosen: RenderScale? { if case .chosen(let scale) = outcome { scale } else { nil } }
        public func step(_ scale: RenderScale) -> StepResult? { steps.last { $0.scale == scale } }
        public var decisive: StepResult? { chosen.map(step) ?? steps.last }
        public var gamesOwnSize: PixelSize? { if case .notPossible(let size) = outcome { size } else { nil } }
        public func upscales(_ now: Setting) -> Bool {
            (now.source == .game || now.upscales) && (gamesOwnSize.map { $0.pixels < screen.ownSize.pixels } ?? false) || now.scale < screen.most
        }
        public var ownScene: PixelSize? {
            chosen.flatMap(step)?.ownScene
        }
        public var loadFollowsResolution: Bool {
            guard ownScene == nil, let low = steps.min(by: { $0.scale < $1.scale }), let high = steps.max(by: { $0.scale < $1.scale }),
                  low.scale < high.scale, low.gpu > 0 else { return false }
            return high.gpu / low.gpu >= 1 + 0.3 * (pow(high.scale.value / low.scale.value, 2) - 1)
        }
    }

    public struct RunningCalibration: Hashable, Codable, Sendable {
        public var started: Date
        public var context: Context
        public var screen: GameScreen
        public var before: Setting
        public var steps: [StepResult] = []
        public var next: RenderScale
        public var known: [StepResult] = []
        public var moved = false
        public init(started: Date, context: Context, screen: GameScreen, before: Setting, next: RenderScale) {
            self.started = started; self.context = context; self.screen = screen; self.before = before; self.next = next
        }
    }

    public struct MacCalibration: Hashable, Codable, Sendable {
        public struct Step: Hashable, Codable, Sendable {
            public var scale: RenderScale
            public var draw: Double
            public var upscale: Double
            public var total: Double { draw + upscale }
            public init(scale: RenderScale, draw: Double, upscale: Double) { self.scale = scale; self.draw = draw; self.upscale = upscale }
        }
        public var date: Date
        public var gpu: String
        public var screen: GameScreen
        public var steps: [Step]
        public var limit: Double
        public var chosen: RenderScale
        public var games: Int
        public var before: Setting
        public init(date: Date, gpu: String, screen: GameScreen, steps: [Step], limit: Double, chosen: RenderScale, games: Int, before: Setting) {
            self.date = date; self.gpu = gpu; self.screen = screen; self.steps = steps; self.limit = limit
            self.chosen = chosen; self.games = games; self.before = before
        }
    }

    public static func tanninDefault(_ screen: GameScreen) -> Setting {
        let pixels = screen.ownSize.pixels
        let scale: RenderScale = pixels >= 5_000_000 ? .half : pixels >= 3_000_000 ? RenderScale(2, 3) : .full
        return Setting(scale: scale.times(screen.most), source: .tannin)
    }

    public static func macSetting(_ screen: GameScreen, defaults: UserDefaults, byHand: Bool = true) -> Setting {
        if byHand, defaults.string(forKey: defaultHandKey) == followsDefault { return tanninDefault(screen) }
        if byHand, let set = defaults.string(forKey: defaultHandKey).flatMap(RenderScale.init) {
            return Setting(scale: set.times(screen.most), source: .macByHand)
        }
        if let calibrated = macCalibration(screen, defaults: defaults) { return Setting(scale: calibrated.chosen, source: .mac) }
        return tanninDefault(screen)
    }

    public static func setting(_ libraryID: String, screen: GameScreen, defaults: UserDefaults, byHand: Bool = true) -> Setting {
        if byHand, defaults.dictionary(forKey: gameHandKey)?[libraryID] as? String == followsDefault { return macSetting(screen, defaults: defaults) }
        if byHand, let set = handScale(libraryID, defaults: defaults) { return Setting(scale: set.times(screen.most), source: .gameByHand) }
        if let outcome = calibration(libraryID, screen: screen, defaults: defaults)?.outcome {
            switch outcome {
            case .chosen(let scale): return Setting(scale: scale, source: .game)
            case .notPossible: return Setting(scale: screen.most, source: .game)
            }
        }
        return macSetting(screen, defaults: defaults)
    }

    public static func handScale(_ libraryID: String, defaults: UserDefaults) -> RenderScale? {
        (defaults.dictionary(forKey: gameHandKey)?[libraryID] as? String).flatMap(RenderScale.init)
    }

    public static func setByHand(_ libraryID: String, _ scale: RenderScale?, defaults: UserDefaults) {
        var all = defaults.dictionary(forKey: gameHandKey) as? [String: String] ?? [:]
        all[libraryID] = scale?.text
        defaults.set(all, forKey: gameHandKey)
    }

    public static func setToDefault(_ libraryID: String, defaults: UserDefaults) {
        var all = defaults.dictionary(forKey: gameHandKey) as? [String: String] ?? [:]
        all[libraryID] = followsDefault
        defaults.set(all, forKey: gameHandKey)
    }

    public static func setDefaultToTannins(defaults: UserDefaults) { defaults.set(followsDefault, forKey: defaultHandKey) }

    public static func setDefaultByHand(_ scale: RenderScale?, defaults: UserDefaults) {
        if let scale { defaults.set(scale.text, forKey: defaultHandKey) } else { defaults.removeObject(forKey: defaultHandKey) }
    }

    public static func migrate(defaults: UserDefaults) {
        if let old = defaults.dictionary(forKey: "metalFXOverrides") as? [String: Bool] {
            for (id, on) in old where handScale(id, defaults: defaults) == nil { setByHand(id, on ? .half : .full, defaults: defaults) }
        }
        if let old = defaults.dictionary(forKey: "metalFXMacMeasurement"), let on = defaults.object(forKey: "metalFXUpscaling") as? Bool,
           let time = old["milliseconds"] as? Double, let rate = old["refreshRate"] as? Int, on != (time <= 100 / Double(max(rate, 1))) {
            setDefaultByHand(on ? .half : .full, defaults: defaults)
        }
        for key in ["metalFXOverrides", "metalFXMacMeasurement", "metalFXUpscaling", "metalFXGameMeasurements", "metalFXCalibrating",
                    "metalFXCalibrationStopped"] { defaults.removeObject(forKey: key) }
    }

    private static func read<T: Decodable>(_ key: String, _ defaults: UserDefaults) -> T? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private static func write(_ value: some Encodable, _ key: String, _ defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }

    public static func calibrations(_ libraryID: String, defaults: UserDefaults) -> [String: GameCalibration] {
        (read(gamesKey, defaults) as [String: [String: GameCalibration]]?)?[libraryID] ?? [:]
    }

    public static func calibration(_ libraryID: String, screen: GameScreen, defaults: UserDefaults) -> GameCalibration? {
        calibrations(libraryID, defaults: defaults)[screen.key]
    }

    static func save(_ calibration: GameCalibration, for libraryID: String, defaults: UserDefaults) {
        var all: [String: [String: GameCalibration]] = read(gamesKey, defaults) ?? [:]
        all[libraryID, default: [:]][calibration.screen.key] = calibration
        write(all, gamesKey, defaults)
    }

    public static func macCalibration(_ screen: GameScreen, defaults: UserDefaults) -> MacCalibration? {
        (read(macKey, defaults) as [String: MacCalibration]?)?[screen.key]
    }

    public static func hasMacCalibration(defaults: UserDefaults) -> Bool { defaults.data(forKey: macKey) != nil }

    public static func save(_ calibration: MacCalibration, defaults: UserDefaults) {
        var all: [String: MacCalibration] = read(macKey, defaults) ?? [:]
        all[calibration.screen.key] = calibration
        write(all, macKey, defaults)
    }

    public static func gameChoices(_ screen: GameScreen, gpu: String, defaults: UserDefaults) -> [RenderScale] {
        let all: [String: [String: GameCalibration]] = read(gamesKey, defaults) ?? [:]
        return all.values.compactMap { $0[screen.key] }.filter { $0.context.gpu == gpu && $0.loadFollowsResolution }
            .compactMap(\.chosen).sorted()
    }

    public static func chooseForMac(_ steps: [MacCalibration.Step], limit: Double, games: [RenderScale]) -> RenderScale {
        if games.count >= 2 { return games[(games.count - 1) / 2] }
        return steps.filter { $0.total <= limit }.map(\.scale).max() ?? steps.map(\.scale).min() ?? .full
    }

    public static func macFrameLimit(refreshRate: Int) -> Double { 1000 / UpscalingRule.target(refreshRate: refreshRate) }

    private static func allRunning(_ defaults: UserDefaults) -> [String: RunningCalibration] { read(runningKey, defaults) ?? [:] }

    public static func running(_ libraryID: String, defaults: UserDefaults) -> RunningCalibration? { allRunning(defaults)[libraryID] }

    public static func calibrating(defaults: UserDefaults) -> [String] { allRunning(defaults).keys.sorted() }

    public static func isCalibrating(_ libraryID: String, defaults: UserDefaults) -> Bool { running(libraryID, defaults: defaults) != nil }

    static func setRunning(_ running: RunningCalibration?, _ libraryID: String, defaults: UserDefaults) {
        var all = allRunning(defaults)
        all[libraryID] = running
        write(all, runningKey, defaults)
    }

    public static func startCalibration(_ libraryID: String, screen: GameScreen, context: Context, defaults: UserDefaults, date: Date = Date()) {
        close(libraryID, defaults: defaults)
        let before = setting(libraryID, screen: screen, defaults: defaults)
        var running = RunningCalibration(started: date, context: context, screen: screen, before: before, next: screen.most)
        running.known = evidence(libraryID, screen: screen, context: context, defaults: defaults)
        setRunning(running, libraryID, defaults: defaults)
    }

    private static func evidence(_ libraryID: String, screen: GameScreen, context: Context, defaults: UserDefaults) -> [StepResult] {
        guard let last = calibration(libraryID, screen: screen, defaults: defaults), last.context == context, last.screen == screen else { return [] }
        return last.evidence
    }

    public static func stopCalibration(_ libraryID: String, defaults: UserDefaults) { setRunning(nil, libraryID, defaults: defaults) }

    @discardableResult
    static func add(_ step: StepResult, to libraryID: String, screens: [GameScreen], defaults: UserDefaults, date: Date = Date()) -> GameCalibration? {
        guard var running = running(libraryID, defaults: defaults) else { return nil }
        if step.screen != running.screen.size, let other = screens.first(where: { $0.size == step.screen }) {
            setScreen(other, for: libraryID, defaults: defaults)
            running.screen = other
            running.steps = []
            running.before = setting(libraryID, screen: other, defaults: defaults)
            running.known = evidence(libraryID, screen: other, context: running.context, defaults: defaults)
            running.next = other.most
            running.moved = step.scale != other.most
            if running.moved {
                setRunning(running, libraryID, defaults: defaults)
                return nil
            }
        }
        let same = running.steps.contains { $0.scale != step.scale && $0.size == step.size && $0.window == step.window }
        running.moved = false
        running.steps.append(step)
        let outcome: Outcome
        if !step.followed || same {
            outcome = .notPossible(step.size)
        } else {
            switch UpscalingRule.next(running.steps, steps: running.screen.steps, refreshRate: running.screen.refreshRate, known: running.known) {
            case .measure(let scale):
                running.next = scale
                setRunning(running, libraryID, defaults: defaults)
                return nil
            case .choose(let scale): outcome = .chosen(scale)
            }
        }
        var done = GameCalibration(date: date, context: running.context, screen: running.screen, steps: running.steps,
                                   limit: UpscalingRule.limit(running.steps, steps: running.screen.steps, refreshRate: running.screen.refreshRate, known: running.known),
                                   outcome: outcome, before: running.before, known: running.known)
        done.open = true
        save(done, for: libraryID, defaults: defaults)
        setRunning(nil, libraryID, defaults: defaults)
        return done
    }

    public static func gameScreen(_ libraryID: String, connected: [GameScreen], defaults: UserDefaults) -> GameScreen? {
        let key = defaults.dictionary(forKey: screensKey)?[libraryID] as? String
        return connected.first { $0.key == key } ?? connected.first
    }

    public static func setScreen(_ screen: GameScreen, for libraryID: String, defaults: UserDefaults) {
        var all = defaults.dictionary(forKey: screensKey) as? [String: String] ?? [:]
        all[libraryID] = screen.key
        defaults.set(all, forKey: screensKey)
    }

    static func rule(_ game: Game, scale: RenderScale, measure: RunningCalibration? = nil, known: StepResult? = nil) -> String {
        var fields = ["exe=\(game.match)", "dpi_aware=true", "env=\(variable)=auto"]
        if !scale.isFull { fields.append("env=\(scaleVariable)=\(scale.text)") }
        if let measure {
            fields.append(measureField(game))
            let limit = UpscalingRule.limit(measure.steps, steps: measure.screen.steps, refreshRate: measure.screen.refreshRate, known: measure.known)
            fields.append("env=\(limitVariable)=" + String(format: "%.1f", limit))
            if let passes = measure.steps.first?.passes, passes > 0 { fields.append("env=\(passesVariable)=" + String(format: "%.1f", passes)) }
        }
        if let known {
            fields.append(measureField(game))
            fields.append("env=\(knownVariable)=" + String(format: "%.1f/%.2f", known.fps, known.gpu))
        }
        return fields.joined(separator: ";")
    }

    static func measureField(_ game: Game) -> String { "env=\(measureVariable)=\(measureRoot)\\\(game.folder)" }

    public static func environment(_ games: [Game], connected: [GameScreen], defaults: UserDefaults, supported: Bool) -> [String: String] {
        guard supported else { return [:] }
        let rules = games.sorted { $0.id < $1.id }.compactMap { game -> String? in
            let id = game.id
            if let running = running(id, defaults: defaults) { return rule(game, scale: running.next, measure: running) }
            guard let screen = gameScreen(id, connected: connected, defaults: defaults) else { return nil }
            let setting = setting(id, screen: screen, defaults: defaults)
            let calibration = setting.source == .game ? calibration(id, screen: screen, defaults: defaults) : nil
            let known = calibration?.chosen != nil ? calibration?.step(setting.scale) : nil
            return setting.upscales || calibration != nil ? rule(game, scale: setting.scale, known: known) : nil
        }
        return rules.isEmpty ? [:] : [compatdbVariable: rules.joined(separator: "\n")]
    }

    public static func earlierEnvironment(_ games: [Game], connected: [GameScreen], defaults: UserDefaults, supported: Bool, logicalMode: Bool) -> [String: String] {
        guard supported else { return [:] }
        let rules = games.sorted { $0.id < $1.id }.compactMap { game -> String? in
            guard let screen = gameScreen(game.id, connected: connected, defaults: defaults),
                  setting(game.id, screen: screen, defaults: defaults).upscales else { return nil }
            return (["exe=\(game.match)"] + (logicalMode ? ["dpi_aware=false"] : []) + ["env=\(variable)=auto"]).joined(separator: ";")
        }
        guard !rules.isEmpty else { return [:] }
        return [compatdbVariable: rules.joined(separator: "\n")].merging(logicalMode ? [logicalModeVariable: "1"] : [:]) { $1 }
    }

    public static func measures(_ game: Game, environment: [String: String]) -> Bool {
        (environment[compatdbVariable] ?? "").split(whereSeparator: \.isNewline).contains { line in
            let fields = line.split(separator: ";").map(String.init)
            return fields.first == "exe=\(game.match)" && fields.contains(measureField(game)) && !fields.contains { $0.hasPrefix("env=\(knownVariable)=") }
        }
    }

    public static func applies(entry: GameDBEntry?, settings: BottleSettings, osMajor: Int = Renderer.hostMacOSMajor) -> Bool {
        let wanted = settings.rendererExplicit ? nil : entry?.effectiveRenderer(osMajor: osMajor)
        return (wanted ?? settings.renderer) == .dxmt
    }

    private static let supportCache = OSAllocatedUnfairLock(initialState: [String: Bool]())

    public static func engineSupports(engineDir: URL) -> Bool { engine(engineDir, knows: limitVariable) }

    public static func engineUpscalesTheEarlierWay(engineDir: URL) -> Bool {
        !engineSupports(engineDir: engineDir) && engine(engineDir, knows: earlierVariable)
    }

    private static func engine(_ engineDir: URL, knows name: String) -> Bool {
        let dlls = ["x86_64-windows", "aarch64-windows"].map { engineDir.appending(path: "lib/wine/dxgi/dxmt/\($0)/d3d11.dll") }
        guard let dll = dlls.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else { return false }
        let modified = (try? dll.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)?.timeIntervalSince1970 ?? 0
        let key = "\(name) \(dll.path)@\(modified)"
        if let known = supportCache.withLock({ $0[key] }) { return known }
        let found = (try? Data(contentsOf: dll, options: .mappedIfSafe))?.range(of: Data(name.utf8)) != nil
        supportCache.withLock { $0[key] = found }
        return found
    }

    public static var supported: Bool {
        MTLCreateSystemDefaultDevice().map { MTLFXSpatialScalerDescriptor.supportsDevice($0) } ?? false
    }

    static func fields(_ text: String) -> [String: String] {
        var fields: [String: String] = [:]
        for line in text.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: " ", maxSplits: 1).map(String.init)
            if parts.count == 2, fields[parts[0]] == nil { fields[parts[0]] = parts[1].trimmingCharacters(in: .whitespacesAndNewlines) }
        }
        return fields
    }

    public static func folder(bottle: URL, game: Game) -> URL { bottle.appending(path: "drive_c/tannin/metalfx/\(game.folder)") }

    private static func modified(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }

    private static func files(_ type: String, _ game: Game, bottle: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: folder(bottle: bottle, game: game), includingPropertiesForKeys: [.contentModificationDateKey])) ?? [])
            .filter { $0.pathExtension == type && !steamPrograms.contains($0.deletingPathExtension().lastPathComponent.lowercased()) }
            .sorted { modified($0) > modified($1) }
    }

    private static func request(_ type: String, _ game: Game, bottle: URL) -> Bool {
        guard let state = files("state", game, bottle: bottle).first else { return false }
        return FileManager.default.createFile(atPath: state.deletingPathExtension().appendingPathExtension(type).path, contents: Data())
    }

    @discardableResult
    public static func measureNow(_ game: Game, bottle: URL) -> Bool { request("start", game, bottle: bottle) }

    public static func measureRequested(_ game: Game, bottle: URL) -> Bool { !files("start", game, bottle: bottle).isEmpty }

    public static func hasResult(_ game: Game, bottle: URL) -> Bool { !files("txt", game, bottle: bottle).isEmpty }

    public static func requestStop(_ game: Game, bottle: URL) { _ = request("stop", game, bottle: bottle) }

    public static func clear(_ game: Game, bottle: URL) {
        for type in ["state", "txt", "samples", "start", "stop"] {
            for file in files(type, game, bottle: bottle) { try? FileManager.default.removeItem(at: file) }
        }
    }

    public enum Collected: Equatable, Sendable {
        case none
        case heavier(Load)
        case step(StepResult)
        case done(GameCalibration)
    }

    @discardableResult
    public static func collect(_ game: Game, bottle: URL, screens: [GameScreen], defaults: UserDefaults, date: Date = Date()) -> Collected {
        let id = game.id
        if let note = files("heavier", game, bottle: bottle).first {
            let fields = (try? String(contentsOf: note, encoding: .utf8)).map(fields) ?? [:]
            try? FileManager.default.removeItem(at: note)
            if let fps = fields["fps"].flatMap(Double.init), let gpu = fields["gpu"].flatMap(Double.init),
               let screen = gameScreen(id, connected: screens, defaults: defaults), var last = calibration(id, screen: screen, defaults: defaults) {
                let load = Load(fps: fps, gpu: gpu)
                last.heavier = load
                save(last, for: id, defaults: defaults)
                return .heavier(load)
            }
        }
        guard let file = files("txt", game, bottle: bottle).first,
              var step = (try? String(contentsOf: file, encoding: .utf8)).flatMap(StepResult.init(text:)) else { return .none }
        reopen(id, for: step, defaults: defaults)
        guard let running = running(id, defaults: defaults), step.scale == running.next else {
            for file in files("txt", game, bottle: bottle) { try? FileManager.default.removeItem(at: file) }
            return .none
        }
        let kept = folder(bottle: bottle, game: game).appending(path: "steps")
        try? FileManager.default.createDirectory(at: kept, withIntermediateDirectories: true)
        let stamp = ISO8601DateFormatter().string(from: date).replacingOccurrences(of: ":", with: "")
        let name = "\(stamp)-\(step.scale.part)-\(step.scale.whole)"
        for type in ["txt", "samples"] {
            let target = kept.appending(path: "\(name).\(type)")
            try? FileManager.default.removeItem(at: target)
            try? FileManager.default.moveItem(at: file.deletingPathExtension().appendingPathExtension(type), to: target)
            if type == "samples" { step.samples = target.path }
        }
        if let done = add(step, to: id, screens: screens, defaults: defaults, date: date) { return .done(done) }
        return .step(step)
    }

    private static func reopen(_ libraryID: String, for step: StepResult, defaults: UserDefaults) {
        if var running = running(libraryID, defaults: defaults) {
            guard step.scale != running.next, running.steps.last?.scale == step.scale else { return }
            running.steps.removeLast()
            running.next = step.scale
            setRunning(running, libraryID, defaults: defaults)
            return
        }
        guard let last = calibrations(libraryID, defaults: defaults).values.first(where: \.open), last.steps.last?.scale == step.scale else { return }
        var running = RunningCalibration(started: last.date, context: last.context, screen: last.screen, before: last.before, next: step.scale)
        running.steps = last.steps.dropLast()
        running.known = last.known
        setRunning(running, libraryID, defaults: defaults)
        remove(last, for: libraryID, defaults: defaults)
    }

    private static func remove(_ calibration: GameCalibration, for libraryID: String, defaults: UserDefaults) {
        var all: [String: [String: GameCalibration]] = read(gamesKey, defaults) ?? [:]
        all[libraryID]?[calibration.screen.key] = nil
        write(all, gamesKey, defaults)
    }

    public static func close(_ libraryID: String, defaults: UserDefaults) {
        for var calibration in calibrations(libraryID, defaults: defaults).values where calibration.open {
            calibration.open = false
            save(calibration, for: libraryID, defaults: defaults)
        }
    }

    public struct Sample: Equatable, Sendable {
        public var second: Int
        public var fps: Double
        public var passes: Double
        public var gpu: Double
        public var longest: Double
        public var heavy: Bool
        public var counted: Bool
        public var stage: Int
        public var size: PixelSize
        public var scene: PixelSize
    }

    public static func parseSamples(_ text: String) -> [Sample] {
        let all = text.split(whereSeparator: \.isNewline).compactMap { line -> Sample? in
            let parts = line.split(separator: " ").map(String.init)
            guard parts.count == 10, let second = Int(parts[0]), let fps = Double(parts[1]), let passes = Double(parts[2]), let gpu = Double(parts[3]),
                  let longest = Double(parts[4]), let stage = Int(parts[7]), let size = PixelSize(parts[8]), let scene = PixelSize(parts[9]) else { return nil }
            return Sample(second: second, fps: fps, passes: passes, gpu: gpu, longest: longest, heavy: parts[5] == "1", counted: parts[6] == "1",
                          stage: stage, size: size, scene: scene)
        }
        let restart = all.indices.last { $0 > 0 && all[$0].second <= all[$0 - 1].second }
        return restart.map { Array(all[$0...]) } ?? all
    }

    public static func samples(_ game: Game, bottle: URL) -> [Sample] {
        files("samples", game, bottle: bottle).first.flatMap { try? String(contentsOf: $0, encoding: .utf8) }.map(parseSamples) ?? []
    }

    public struct Status: Equatable, Sendable {
        public enum Phase: String, Sendable { case start, steady, measure, done }
        public struct Count: Equatable, Sendable {
            public var value: Int
            public var limit: Int
            public init(_ value: Int, _ limit: Int) { self.value = value; self.limit = limit }
            var part: Double { limit > 0 ? min(Double(value) / Double(limit), 1) : 0 }
        }
        public var phase: Phase
        public var paused = false
        public var idle: TimeInterval = 0
        public var wait = Count(0, 0)
        public var steady = Count(0, 0)
        public var window = Count(0, 0)
        public var second = Count(0, 0)
        public var fps = 0.0
        public var size: PixelSize?
        public var canMeasureNow: Bool { phase == .start || phase == .steady }
        public var progress: Double {
            switch phase {
            case .start: wait.part * 0.5
            case .steady: 0.5 + steady.part * 0.1
            case .measure: 0.6 + 0.4 * Count(window.value * second.limit + second.value, window.limit * second.limit).part
            case .done: 1
            }
        }
    }

    public static func parseStatus(_ text: String) -> Status? {
        let fields = fields(text)
        guard let phase = fields["phase"].flatMap(Status.Phase.init(rawValue:)) else { return nil }
        func count(_ key: String) -> Status.Count {
            let parts = (fields[key] ?? "").split(separator: " ").compactMap { Int($0) }
            return parts.count == 2 ? .init(parts[0], parts[1]) : .init(0, 0)
        }
        var status = Status(phase: phase)
        status.paused = fields["paused"] == "1"
        status.wait = count("wait")
        status.steady = count("steady")
        status.window = count("window")
        status.second = count("second")
        status.fps = fields["now"].flatMap(Double.init) ?? 0
        status.size = fields["size"].flatMap(PixelSize.init)
        return status
    }

    public static func status(_ game: Game, bottle: URL, now: Date = Date()) -> Status? {
        for file in files("state", game, bottle: bottle) {
            guard var status = (try? String(contentsOf: file, encoding: .utf8)).flatMap(parseStatus) else { continue }
            status.idle = max(now.timeIntervalSince(modified(file)), 0)
            if status.phase != .done, status.idle > 3 { status.paused = true }
            return status
        }
        return nil
    }
}
