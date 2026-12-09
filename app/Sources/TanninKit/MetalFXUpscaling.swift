import Foundation
import Metal
import MetalFX

public enum MetalFXUpscaling {
    public static let settingKey = "metalFXUpscaling"
    public static let macMeasurementKey = "metalFXMacMeasurement"
    public static let overridesKey = "metalFXOverrides"
    public static let gameMeasurementsKey = "metalFXGameMeasurements"
    public static let calibratingKey = "metalFXCalibrating"
    public static let keepVariable = "DXMT_METALFX_MEASURE_KEEP"
    public static let keepRatio = 0.97
    public static let logicalScaleVariable = "WINE_LOGICAL_MODE_SCALE"
    public static let variable = "DXMT_METALFX_SPATIAL_SWAPCHAIN"
    public static let measureVariable = "DXMT_METALFX_MEASURE"
    static let steamPrograms: Set<String> = ["steam.exe", "steamwebhelper.exe", "steamservice.exe"]

    public struct MacMeasurement: Equatable, Sendable {
        public var milliseconds: Double
        public var width: Int
        public var height: Int
        public var refreshRate: Int
        public init(milliseconds: Double, width: Int, height: Int, refreshRate: Int) {
            self.milliseconds = milliseconds; self.width = width; self.height = height; self.refreshRate = refreshRate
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

    public static func parse(_ text: String) -> GameMeasurement? {
        var fields: [String: String] = [:]
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: " ", maxSplits: 1).map(String.init)
            if parts.count == 2 { fields[parts[0]] = parts[1].trimmingCharacters(in: .whitespaces) }
        }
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
                                   logicalScale: Double = 1) -> [String: String] {
        guard isOn(libraryID, defaults: defaults, supported: supported) else { return [:] }
        var env = [variable: "auto"]
        if logicalScale > 1 { env[logicalScaleVariable] = String(format: "%g", logicalScale) }
        if !withFriends, isCalibrating(libraryID, defaults: defaults) {
            env[measureVariable] = "C:\\tannin\\metalfx\\\(appid)"
            env[keepVariable] = String(keepRatio)
        }
        return env
    }

    public static func applies(entry: GameDBEntry?, settings: BottleSettings, osMajor: Int = Renderer.hostMacOSMajor) -> Bool {
        let wanted = settings.rendererExplicit ? nil : entry?.effectiveRenderer(osMajor: osMajor)
        return (wanted ?? settings.renderer) == .dxmt
    }

    public static func folder(bottle: URL, appid: Int) -> URL {
        bottle.appending(path: "drive_c/tannin/metalfx/\(appid)")
    }

    @discardableResult
    public static func collect(appid: Int, libraryID: String, bottle: URL, defaults: UserDefaults) -> GameMeasurement? {
        let folder = folder(bottle: bottle, appid: appid)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        let readings = files.filter { !steamPrograms.contains($0.deletingPathExtension().lastPathComponent.lowercased()) }
            .compactMap { (try? String(contentsOf: $0, encoding: .utf8)).flatMap(parse) }
        for file in files { try? FileManager.default.removeItem(at: file) }
        guard let found = readings.first(where: { choice(for: $0) != nil }) ?? readings.first else { return nil }
        var all = defaults.dictionary(forKey: gameMeasurementsKey) as? [String: String] ?? [:]
        all[libraryID] = text(found)
        defaults.set(all, forKey: gameMeasurementsKey)
        stopCalibration(libraryID, defaults: defaults)
        return found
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
    }

    public static func stopCalibration(_ libraryID: String, defaults: UserDefaults) {
        defaults.set(calibrating(defaults).filter { $0 != libraryID }, forKey: calibratingKey)
    }

    public static func isCalibrating(_ libraryID: String, defaults: UserDefaults) -> Bool {
        calibrating(defaults).contains(libraryID)
    }

    public static func isSetByHand(_ libraryID: String, defaults: UserDefaults) -> Bool { overrides(defaults)[libraryID] != nil }

    public static func gameMeasurement(_ libraryID: String, defaults: UserDefaults) -> GameMeasurement? {
        (defaults.dictionary(forKey: gameMeasurementsKey) as? [String: String])?[libraryID].flatMap(parse)
    }

    public static func macMeasurement(defaults: UserDefaults) -> MacMeasurement? {
        guard let d = defaults.dictionary(forKey: macMeasurementKey), let ms = d["milliseconds"] as? Double,
              let w = d["width"] as? Int, let h = d["height"] as? Int, let hz = d["refreshRate"] as? Int else { return nil }
        return MacMeasurement(milliseconds: ms, width: w, height: h, refreshRate: hz)
    }

    public static func save(_ measurement: MacMeasurement, defaults: UserDefaults) {
        defaults.set(["milliseconds": measurement.milliseconds, "width": measurement.width, "height": measurement.height,
                      "refreshRate": measurement.refreshRate], forKey: macMeasurementKey)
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
        return MacMeasurement(milliseconds: times[times.count / 2], width: width, height: height, refreshRate: refreshRate)
    }

    private static func calibrating(_ defaults: UserDefaults) -> [String] {
        defaults.stringArray(forKey: calibratingKey) ?? []
    }

    private static func overrides(_ defaults: UserDefaults) -> [String: Bool] {
        defaults.dictionary(forKey: overridesKey) as? [String: Bool] ?? [:]
    }

    private static func text(_ measurement: GameMeasurement) -> String {
        switch measurement {
        case .fullResolution(let size): return "full \(size)\n"
        case .upscaled(let with, let without, let input, let output):
            return "input \(input)\noutput \(output)\non \(with)\noff \(without)\n"
        }
    }
}
