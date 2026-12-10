import Foundation
import os
import Metal
import MetalFX

public enum MetalFXUpscaling {
    public static let settingKey = "metalFXUpscaling"
    public static let macMeasurementKey = "metalFXMacMeasurement"
    public static let overridesKey = "metalFXOverrides"
    public static let gameMeasurementsKey = "metalFXGameMeasurements"
    public static let calibratingKey = "metalFXCalibrating"
    public static let stoppedKey = "metalFXCalibrationStopped"
    public static let keepVariable = "DXMT_METALFX_MEASURE_KEEP"
    public static let keepRatio = 0.97
    public static let logicalModeVariable = "WINE_LOGICAL_MODE"
    public static let variable = "DXMT_METALFX_SPATIAL_SWAPCHAIN"
    public static let measureVariable = "DXMT_METALFX_MEASURE"
    public static let appsVariable = "DXMT_METALFX_MEASURE_APPS"
    public static let measureRoot = "C:\\tannin\\metalfx"
    static let steamPrograms: Set<String> = ["steam.exe", "steamwebhelper.exe", "steamservice.exe"]

    public struct MacMeasurement: Equatable, Sendable {
        public var milliseconds: Double
        public var width: Int
        public var height: Int
        public var refreshRate: Int
        public var gpu: String
        public var date: Date?
        public init(milliseconds: Double, width: Int, height: Int, refreshRate: Int, gpu: String = "", date: Date? = nil) {
            self.milliseconds = milliseconds; self.width = width; self.height = height; self.refreshRate = refreshRate
            self.gpu = gpu; self.date = date
        }
    }

    public enum GameMeasurement: Equatable, Sendable {
        case upscaled(with: Double, without: Double, input: String, output: String)
        case fullResolution(String)
    }

    public static func choice(for measurement: MacMeasurement) -> Bool {
        measurement.milliseconds <= 100 / Double(max(measurement.refreshRate, 1))
    }

    public static func choice(for measurement: GameMeasurement) -> Bool? {
        guard case .upscaled(let with, let without, _, _) = measurement else { return nil }
        return with >= without * keepRatio
    }

    static func fields(_ text: String) -> [String: String] {
        var fields: [String: String] = [:]
        for line in text.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: " ", maxSplits: 1).map(String.init)
            if parts.count == 2 { fields[parts[0]] = parts[1].trimmingCharacters(in: .whitespacesAndNewlines) }
        }
        return fields
    }

    public static func parse(_ text: String) -> GameMeasurement? {
        let fields = self.fields(text)
        if let full = fields["full"] { return .fullResolution(full) }
        guard let input = fields["input"], let output = fields["output"],
              let with = fields["on"].flatMap(Double.init), let without = fields["off"].flatMap(Double.init) else { return nil }
        return .upscaled(with: with, without: without, input: input, output: output)
    }

    public static func isOn(defaults: UserDefaults, supported: Bool) -> Bool {
        supported && (defaults.object(forKey: settingKey) as? Bool ?? true)
    }

    public static func isOn(_ libraryID: String, defaults: UserDefaults, supported: Bool) -> Bool {
        guard supported else { return false }
        if isCalibrating(libraryID, defaults: defaults) { return true }
        if let set = overrides(defaults)[libraryID] { return set }
        if let measured = gameMeasurement(libraryID, defaults: defaults).flatMap(choice(for:)) { return measured }
        return isOn(defaults: defaults, supported: supported)
    }

    public static func environment(libraryID: String, appid: Int, defaults: UserDefaults, supported: Bool, withFriends: Bool,
                                   logicalMode: Bool = false) -> [String: String] {
        guard isOn(libraryID, defaults: defaults, supported: supported) else { return [:] }
        var env = [variable: "auto"]
        if logicalMode {
            env[logicalModeVariable] = "1"
            env["WINE_COMPATDB"] = "exe=steam:\(appid);dpi_aware=false"
        }
        if !withFriends, isCalibrating(libraryID, defaults: defaults) {
            env[measureVariable] = "C:\\tannin\\metalfx\\\(appid)"
            env[keepVariable] = String(keepRatio)
        }
        return env
    }

    public static func calibrationEnvironment(appids: [Int], defaults: UserDefaults, supported: Bool, logicalMode: Bool,
                                              measuresByApp: Bool) -> [String: String] {
        let ids = appids.sorted().filter { isCalibrating(PlayLink.Target.steam(appid: $0).libraryID, defaults: defaults) }
        guard supported, let first = ids.first else { return [:] }
        guard measuresByApp else {
            return environment(libraryID: PlayLink.Target.steam(appid: first).libraryID, appid: first, defaults: defaults,
                               supported: supported, withFriends: false, logicalMode: logicalMode)
        }
        var env = [variable: "auto", measureVariable: measureRoot, appsVariable: ids.map(String.init).joined(separator: ","),
                   keepVariable: String(keepRatio)]
        if logicalMode {
            env[logicalModeVariable] = "1"
            env["WINE_COMPATDB"] = ids.map { "exe=steam:\($0);dpi_aware=false" }.joined(separator: "\n")
        }
        return env
    }

    public static func measures(appid: Int, environment: [String: String]) -> Bool {
        guard let folder = environment[measureVariable] else { return false }
        if folder == measureRoot + "\\\(appid)" { return true }
        return folder == measureRoot && (environment[appsVariable] ?? "").split(separator: ",").contains { $0 == String(appid) }
    }

    public static func applies(entry: GameDBEntry?, settings: BottleSettings, osMajor: Int = Renderer.hostMacOSMajor) -> Bool {
        let wanted = settings.rendererExplicit ? nil : entry?.effectiveRenderer(osMajor: osMajor)
        return (wanted ?? settings.renderer) == .dxmt
    }

    private static let supportCache = OSAllocatedUnfairLock(initialState: [String: Bool]())

    public static func engineSupports(engineDir: URL) -> Bool {
        let dll = engineDir.appending(path: "lib/wine/dxgi/dxmt/x86_64-windows/d3d11.dll")
        let modified = (try? dll.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)?.timeIntervalSince1970 ?? 0
        let key = "\(dll.path)@\(modified)"
        if let known = supportCache.withLock({ $0[key] }) { return known }
        let found = (try? Data(contentsOf: dll, options: .mappedIfSafe))?.range(of: Data(keepVariable.utf8)) != nil
        supportCache.withLock { $0[key] = found }
        return found
    }

    private static let appsCache = OSAllocatedUnfairLock(initialState: [String: Bool]())

    public static func engineMeasuresByApp(engineDir: URL) -> Bool {
        let dll = engineDir.appending(path: "lib/wine/dxgi/dxmt/x86_64-windows/d3d11.dll")
        let modified = (try? dll.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)?.timeIntervalSince1970 ?? 0
        let key = "\(dll.path)@\(modified)"
        if let known = appsCache.withLock({ $0[key] }) { return known }
        let found = (try? Data(contentsOf: dll, options: .mappedIfSafe))?.range(of: Data(appsVariable.utf8)) != nil
        appsCache.withLock { $0[key] = found }
        return found
    }

    public static func folder(bottle: URL, appid: Int) -> URL {
        bottle.appending(path: "drive_c/tannin/metalfx/\(appid)")
    }

    @discardableResult
    public static func collect(appid: Int, libraryID: String, bottle: URL, defaults: UserDefaults, context: GameContext? = nil,
                               removeStatus: Bool = true) -> GameMeasurement? {
        let folder = folder(bottle: bottle, appid: appid)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        let stopped = statusFiles(in: folder).contains {
            (try? String(contentsOf: $0, encoding: .utf8)).flatMap(parseStatus)?.phase == .stopped
        }
        let readings = files.filter { $0.pathExtension == "txt" && !steamPrograms.contains($0.deletingPathExtension().lastPathComponent.lowercased()) }
            .compactMap { file -> (text: String, measurement: GameMeasurement)? in
                guard let text = try? String(contentsOf: file, encoding: .utf8), let measurement = parse(text) else { return nil }
                return (text.split(whereSeparator: \.isNewline).joined(separator: "\n") + "\n", measurement)
            }
        for file in files where removeStatus || file.pathExtension == "txt" { try? FileManager.default.removeItem(at: file) }
        guard isCalibrating(libraryID, defaults: defaults) else { return nil }
        guard let found = readings.first(where: { choice(for: $0.measurement) != nil }) ?? readings.first else {
            if stopped, !calibrationStopped(libraryID, defaults: defaults) {
                defaults.set((defaults.stringArray(forKey: stoppedKey) ?? []) + [libraryID], forKey: stoppedKey)
            }
            return nil
        }
        var stored = found.text
        if let context {
            stored += "date \(context.date.timeIntervalSince1970)\nengine \(context.engine)\ngpu \(context.gpu)\n"
            stored += "screen \(context.screen)\nrefresh \(context.refreshRate)\n"
        }
        var all = defaults.dictionary(forKey: gameMeasurementsKey) as? [String: String] ?? [:]
        all[libraryID] = stored
        defaults.set(all, forKey: gameMeasurementsKey)
        stopCalibration(libraryID, defaults: defaults)
        return found.measurement
    }

    public struct CalibrationStatus: Equatable, Sendable {
        public enum Phase: String, Sendable { case start, steady, measure, stopped, done }
        public enum Reason: String, Sendable { case frameRate = "fps", scene }
        public struct Count: Equatable, Sendable {
            public var value: Int
            public var limit: Int
            public init(value: Int, limit: Int) { self.value = value; self.limit = limit }
        }
        public var phase: Phase
        public var wait = Count(value: 0, limit: 0)
        public var steady = Count(value: 0, limit: 0)
        public var window = Count(value: 0, limit: 0)
        public var second = Count(value: 0, limit: 0)
        public var run = 0
        public var failed = Count(value: 0, limit: 0)
        public var agreed = Count(value: 0, limit: 0)
        public var reason: Reason?
        public var paused = false
        public var fps: Double?
        public var keepRatio = MetalFXUpscaling.keepRatio
        public var measurements: [MetalFXUpscaling.Measurement] = []
        public var decision: MetalFXUpscaling.Decision?
        public var canMeasureNow: Bool { phase == .start || phase == .steady }
        public var withMetalFX: Bool { window.value == 1 || window.value == window.limit }
        public var progress: Double {
            func part(_ count: Count) -> Double { count.limit > 0 ? min(Double(count.value) / Double(count.limit), 1) : 0 }
            switch phase {
            case .start: return part(wait)
            case .steady: return part(steady)
            case .measure:
                return part(Count(value: max(window.value - 1, 0) * second.limit + second.value, limit: window.limit * second.limit))
            case .stopped, .done: return 1
            }
        }
    }

    public struct Measurement: Equatable, Sendable {
        public enum Result: String, Sendable { case kept, frameRate = "fps", scene }
        public var number: Int
        public var result: Result
        public var fps: [Double]
        public var passes: [Double]
        public var vote: Bool?
        public var with: Double { (fps[0] + fps[3]) / 2 }
        public var without: Double { (fps[1] + fps[2]) / 2 }
        public var withApart: Double { Self.apart(fps[0], fps[3]) }
        public var withoutApart: Double { Self.apart(fps[1], fps[2]) }
        public var passesApart: Double { Self.apart(passes.min() ?? 0, passes.max() ?? 0) }
        public var withSteady: Bool { withApart <= Self.frameRateLimit }
        public var withoutSteady: Bool { withoutApart <= Self.frameRateLimit }
        public var passesSteady: Bool { passesApart <= Self.passesLimit }
        public static let frameRateLimit = 0.1
        public static let passesLimit = 0.25

        static func apart(_ a: Double, _ b: Double) -> Double {
            let high = max(a, b)
            return high > 0 ? abs(a - b) / high : 0
        }
    }

    public enum Decision: Equatable, Sendable {
        case upscaled(on: Bool, with: Double, without: Double)
        case full(String)
    }

    public struct CalibrationSample: Equatable, Sendable {
        public var second: Int
        public var fps: Double
        public var passes: Double
        public var metalFX: Bool
        public var heavy: Bool
        public var steady: Bool
        public var counted: Bool
        public var measurement: Int
        public var step: Int
        public init(second: Int, fps: Double, passes: Double, metalFX: Bool, heavy: Bool, steady: Bool, counted: Bool, measurement: Int, step: Int) {
            self.second = second; self.fps = fps; self.passes = passes; self.metalFX = metalFX; self.heavy = heavy
            self.steady = steady; self.counted = counted; self.measurement = measurement; self.step = step
        }
    }

    public static func parseSamples(_ text: String) -> [CalibrationSample] {
        let all = text.split(whereSeparator: \.isNewline).compactMap { line -> CalibrationSample? in
            let parts = line.split(separator: " ").map(String.init)
            guard parts.count == 9, let second = Int(parts[0]), let fps = Double(parts[1]), let passes = Double(parts[2]),
                  let measurement = Int(parts[7]), let step = Int(parts[8]) else { return nil }
            let flags = parts[3...6].map { $0 == "1" }
            return CalibrationSample(second: second, fps: fps, passes: passes, metalFX: flags[0], heavy: flags[1], steady: flags[2],
                                     counted: flags[3], measurement: measurement, step: step)
        }
        let restart = all.indices.last { $0 > 0 && all[$0].second <= all[$0 - 1].second }
        return restart.map { Array(all[$0...]) } ?? all
    }

    public static func samples(appid: Int, bottle: URL) -> [CalibrationSample] {
        let files = ((try? FileManager.default.contentsOfDirectory(at: folder(bottle: bottle, appid: appid), includingPropertiesForKeys: [.contentModificationDateKey])) ?? [])
            .filter { $0.pathExtension == "samples" && !steamPrograms.contains($0.deletingPathExtension().lastPathComponent.lowercased()) }
            .sorted { modified($0) > modified($1) }
        return files.first.flatMap { try? String(contentsOf: $0, encoding: .utf8) }.map(parseSamples) ?? []
    }

    static func parseMeasurement(_ parts: [String]) -> Measurement? {
        guard parts.count >= 11, parts[0] == "measurement", let number = Int(parts[1]),
              let result = Measurement.Result(rawValue: parts[2]) else { return nil }
        let values = parts[3..<11].compactMap(Double.init)
        guard values.count == 8 else { return nil }
        let vote = parts.count > 11 ? parts[11] == "on" : nil
        return .init(number: number, result: result, fps: Array(values[0..<4]), passes: Array(values[4..<8]), vote: vote)
    }

    public static func parseStatus(_ text: String) -> CalibrationStatus? {
        let fields = self.fields(text)
        guard let phase = fields["phase"].flatMap(CalibrationStatus.Phase.init(rawValue:)) else { return nil }
        func count(_ key: String) -> CalibrationStatus.Count {
            let parts = (fields[key] ?? "").split(separator: " ").compactMap { Int($0) }
            return .init(value: parts.first ?? 0, limit: parts.count > 1 ? parts[1] : 0)
        }
        var status = CalibrationStatus(phase: phase)
        status.wait = count("wait")
        status.steady = count("steady")
        status.window = count("window")
        status.second = count("second")
        status.run = count("run").value
        status.failed = count("failed")
        status.agreed = count("agreed")
        status.reason = fields["reason"].flatMap(CalibrationStatus.Reason.init(rawValue:))
        status.paused = fields["paused"] == "1"
        status.fps = fields["fps"].flatMap(Double.init)
        if let keep = fields["keep"].flatMap(Double.init) { status.keepRatio = keep }
        for line in text.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: " ").map(String.init)
            if let measurement = parseMeasurement(parts) { status.measurements.append(measurement) }
            if parts.first == "decision", parts.count >= 2 {
                if parts[1] == "full", parts.count == 3 { status.decision = .full(parts[2]) }
                if parts.count == 4, let with = Double(parts[2]), let without = Double(parts[3]) {
                    status.decision = .upscaled(on: parts[1] == "on", with: with, without: without)
                }
            }
        }
        return status
    }

    @discardableResult
    public static func measureNow(appid: Int, bottle: URL) -> Bool {
        guard let file = statusFiles(in: folder(bottle: bottle, appid: appid)).first else { return false }
        return FileManager.default.createFile(atPath: file.deletingPathExtension().appendingPathExtension("start").path, contents: Data())
    }

    public static func measureRequested(appid: Int, bottle: URL) -> Bool {
        statusFiles(in: folder(bottle: bottle, appid: appid)).contains {
            FileManager.default.fileExists(atPath: $0.deletingPathExtension().appendingPathExtension("start").path)
        }
    }

    public static func status(appid: Int, bottle: URL, now: Date = Date()) -> CalibrationStatus? {
        for file in statusFiles(in: folder(bottle: bottle, appid: appid)) {
            guard var status = (try? String(contentsOf: file, encoding: .utf8)).flatMap(parseStatus) else { continue }
            if status.phase != .stopped, status.phase != .done, now.timeIntervalSince(modified(file)) > 3 { status.paused = true }
            return status
        }
        return nil
    }

    private static func modified(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }

    public static func calibrationStopped(_ libraryID: String, defaults: UserDefaults) -> Bool {
        (defaults.stringArray(forKey: stoppedKey) ?? []).contains(libraryID)
    }

    public static func clearStopped(_ libraryID: String, defaults: UserDefaults) {
        guard calibrationStopped(libraryID, defaults: defaults) else { return }
        defaults.set((defaults.stringArray(forKey: stoppedKey) ?? []).filter { $0 != libraryID }, forKey: stoppedKey)
    }

    private static func statusFiles(in folder: URL) -> [URL] {
        return ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [])
            .filter { $0.pathExtension == "state" && !steamPrograms.contains($0.deletingPathExtension().lastPathComponent.lowercased()) }
            .sorted { modified($0) > modified($1) }
    }

    public static func setOverride(_ libraryID: String, on: Bool, defaults: UserDefaults) {
        var all = overrides(defaults)
        all[libraryID] = on
        defaults.set(all, forKey: overridesKey)
        stopCalibration(libraryID, defaults: defaults)
    }

    public static func startCalibration(_ libraryID: String, defaults: UserDefaults) {
        var set = overrides(defaults)
        set[libraryID] = nil
        defaults.set(set, forKey: overridesKey)
        var measured = defaults.dictionary(forKey: gameMeasurementsKey) as? [String: String] ?? [:]
        measured[libraryID] = nil
        defaults.set(measured, forKey: gameMeasurementsKey)
        defaults.set(Array(Set(calibrating(defaults)).union([libraryID])).sorted(), forKey: calibratingKey)
        clearStopped(libraryID, defaults: defaults)
    }

    public static func stopCalibrating(_ libraryID: String, appid: Int, bottle: URL, defaults: UserDefaults) {
        requestStop(appid: appid, bottle: bottle)
        stopCalibration(libraryID, defaults: defaults)
    }

    public static func requestStop(appid: Int, bottle: URL) {
        for file in statusFiles(in: folder(bottle: bottle, appid: appid)) {
            let stop = file.deletingPathExtension().appendingPathExtension("stop")
            if !FileManager.default.fileExists(atPath: stop.path) { FileManager.default.createFile(atPath: stop.path, contents: Data()) }
        }
    }

    public static func stopCalibration(_ libraryID: String, defaults: UserDefaults) {
        clearStopped(libraryID, defaults: defaults)
        defaults.set(calibrating(defaults).filter { $0 != libraryID }, forKey: calibratingKey)
    }

    public static func isCalibrating(_ libraryID: String, defaults: UserDefaults) -> Bool {
        calibrating(defaults).contains(libraryID)
    }

    public struct MacResult: Equatable, Sendable {
        public var milliseconds: Double
        public var on: Bool
    }

    public struct GameResult: Equatable, Sendable {
        public var with: Double
        public var without: Double
        public var turnedOn: Bool?
        public init(with: Double, without: Double, turnedOn: Bool?) {
            self.with = with; self.without = without; self.turnedOn = turnedOn
        }
    }

    public static func macResult(defaults: UserDefaults) -> MacResult? {
        macDetails(defaults: defaults).map { MacResult(milliseconds: $0.milliseconds, on: $0.on) }
    }

    public struct MacDetails: Equatable, Sendable {
        public var date: Date?
        public var gpu: String
        public var width: Int
        public var height: Int
        public var refreshRate: Int
        public var milliseconds: Double
        public var limit: Double
        public var on: Bool
        public var changedByHand: Bool
    }

    public struct GameContext: Equatable, Sendable {
        public var date: Date
        public var engine: String
        public var gpu: String
        public var screen: String
        public var refreshRate: Int
        public init(date: Date, engine: String, gpu: String, screen: String, refreshRate: Int) {
            self.date = date; self.engine = engine; self.gpu = gpu; self.screen = screen; self.refreshRate = refreshRate
        }
    }

    public struct GameDetails: Equatable, Sendable {
        public var date: Date?
        public var engine: String?
        public var gpu: String?
        public var screen: String?
        public var refreshRate: Int?
        public var input: String
        public var output: String?
        public var runs: [[Double]]
        public var with: Double?
        public var without: Double?
        public var turnedOn: Bool?
        public var setByHand: Bool?
    }

    public static func macDetails(defaults: UserDefaults) -> MacDetails? {
        guard let m = macMeasurement(defaults: defaults) else { return nil }
        let on = choice(for: m)
        let setting = defaults.object(forKey: settingKey) as? Bool ?? on
        return MacDetails(date: m.date, gpu: m.gpu, width: m.width, height: m.height, refreshRate: m.refreshRate,
                          milliseconds: m.milliseconds, limit: 100 / Double(max(m.refreshRate, 1)), on: on, changedByHand: setting != on)
    }

    public static func gameDetails(_ libraryID: String, defaults: UserDefaults) -> GameDetails? {
        guard let text = (defaults.dictionary(forKey: gameMeasurementsKey) as? [String: String])?[libraryID],
              let measurement = parse(text) else { return nil }
        let fields = self.fields(text)
        let runs = text.split(whereSeparator: \.isNewline).compactMap { line -> [Double]? in
            let parts = line.split(separator: " ")
            guard parts.first == "run" else { return nil }
            let values = parts.dropFirst().compactMap { Double($0) }
            return values.count == 4 ? values : nil
        }
        var details = GameDetails(date: fields["date"].flatMap(Double.init).map(Date.init(timeIntervalSince1970:)),
                                  engine: fields["engine"], gpu: fields["gpu"], screen: fields["screen"],
                                  refreshRate: fields["refresh"].flatMap { Int($0) }, input: "", output: nil, runs: runs,
                                  with: nil, without: nil, turnedOn: choice(for: measurement), setByHand: overrides(defaults)[libraryID])
        switch measurement {
        case .fullResolution(let size):
            details.input = size
        case .upscaled(let with, let without, let input, let output):
            details.input = input
            details.output = output
            details.with = with
            details.without = without
        }
        return details
    }

    public static func gameResult(_ libraryID: String, defaults: UserDefaults) -> GameResult? {
        guard let d = gameDetails(libraryID, defaults: defaults), let with = d.with, let without = d.without else { return nil }
        return GameResult(with: with, without: without, turnedOn: d.setByHand == nil ? d.turnedOn : nil)
    }

    public static func isSetByHand(_ libraryID: String, defaults: UserDefaults) -> Bool { overrides(defaults)[libraryID] != nil }

    public static func gameMeasurement(_ libraryID: String, defaults: UserDefaults) -> GameMeasurement? {
        (defaults.dictionary(forKey: gameMeasurementsKey) as? [String: String])?[libraryID].flatMap(parse)
    }

    public static func macMeasurement(defaults: UserDefaults) -> MacMeasurement? {
        guard let d = defaults.dictionary(forKey: macMeasurementKey), let ms = d["milliseconds"] as? Double,
              let w = d["width"] as? Int, let h = d["height"] as? Int, let hz = d["refreshRate"] as? Int else { return nil }
        return MacMeasurement(milliseconds: ms, width: w, height: h, refreshRate: hz, gpu: d["gpu"] as? String ?? "", date: d["date"] as? Date)
    }

    public static func save(_ measurement: MacMeasurement, defaults: UserDefaults) {
        var stored: [String: Any] = ["milliseconds": measurement.milliseconds, "width": measurement.width, "height": measurement.height,
                                     "refreshRate": measurement.refreshRate, "gpu": measurement.gpu]
        if let date = measurement.date { stored["date"] = date }
        defaults.set(stored, forKey: macMeasurementKey)
        defaults.set(choice(for: measurement), forKey: settingKey)
    }

    public static var supported: Bool {
        MTLCreateSystemDefaultDevice().map { MTLFXSpatialScalerDescriptor.supportsDevice($0) } ?? false
    }

    public static func measure(width: Int, height: Int, refreshRate: Int) -> MacMeasurement? {
        guard let device = MTLCreateSystemDefaultDevice(), MTLFXSpatialScalerDescriptor.supportsDevice(device),
              let queue = device.makeCommandQueue(), width > 1, height > 1 else { return nil }
        let descriptor = MTLFXSpatialScalerDescriptor()
        descriptor.inputWidth = width / 2
        descriptor.inputHeight = height / 2
        descriptor.outputWidth = width
        descriptor.outputHeight = height
        descriptor.colorTextureFormat = .rgba8Unorm
        descriptor.outputTextureFormat = .rgba8Unorm
        descriptor.colorProcessingMode = .perceptual
        guard let scaler = descriptor.makeSpatialScaler(device: device) else { return nil }
        func texture(_ w: Int, _ h: Int, _ usage: MTLTextureUsage) -> MTLTexture? {
            let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: w, height: h, mipmapped: false)
            t.usage = usage
            t.storageMode = .private
            return device.makeTexture(descriptor: t)
        }
        guard let input = texture(width / 2, height / 2, scaler.colorTextureUsage),
              let output = texture(width, height, scaler.outputTextureUsage) else { return nil }
        scaler.colorTexture = input
        scaler.outputTexture = output
        var times: [Double] = []
        for run in 0..<40 {
            guard let buffer = queue.makeCommandBuffer() else { return nil }
            scaler.encode(commandBuffer: buffer)
            buffer.commit()
            buffer.waitUntilCompleted()
            if run >= 10 { times.append((buffer.gpuEndTime - buffer.gpuStartTime) * 1000) }
        }
        times.sort()
        return MacMeasurement(milliseconds: times[times.count / 2], width: width, height: height, refreshRate: refreshRate,
                              gpu: device.name, date: Date())
    }

    private static func calibrating(_ defaults: UserDefaults) -> [String] {
        defaults.stringArray(forKey: calibratingKey) ?? []
    }

    private static func overrides(_ defaults: UserDefaults) -> [String: Bool] {
        defaults.dictionary(forKey: overridesKey) as? [String: Bool] ?? [:]
    }
}
