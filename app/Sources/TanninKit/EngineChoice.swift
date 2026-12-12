import Foundation

public enum EngineKind: String, CaseIterable, Codable, Sendable {
    case appleSilicon, intel

    public init(manifest: EngineManifest) { self = manifest.isNativeARM64 ? .appleSilicon : .intel }

    public static func steamBottleName(for kind: EngineKind, first firstKind: EngineKind?) -> String {
        guard let firstKind, firstKind != kind else { return "Steam" }
        return kind == .appleSilicon ? "Steam (Apple silicon)" : "Steam (Intel)"
    }
}

public enum EngineChoice: String, CaseIterable, Sendable {
    case automatic, appleSilicon, intel

    public static let defaultsKey = "engineChoice"
    public static let gameDefaultsKey = "gameEngineChoices"
    public static let measurementKey = "engineMeasurement"

    public static func general(_ defaults: UserDefaults) -> EngineChoice {
        defaults.string(forKey: defaultsKey).flatMap(EngineChoice.init(rawValue:)) ?? .automatic
    }

    public static func game(_ libraryID: String, defaults: UserDefaults) -> EngineChoice {
        (defaults.dictionary(forKey: gameDefaultsKey)?[libraryID] as? String).flatMap(EngineChoice.init(rawValue:)) ?? .automatic
    }

    public static func setGame(_ libraryID: String, _ choice: EngineChoice, defaults: UserDefaults) {
        var all = defaults.dictionary(forKey: gameDefaultsKey) ?? [:]
        all[libraryID] = choice == .automatic ? nil : choice.rawValue
        defaults.set(all, forKey: gameDefaultsKey)
    }

    public static func measured(_ defaults: UserDefaults) -> EngineKind? {
        defaults.string(forKey: measurementKey).flatMap(EngineKind.init(rawValue:))
    }

    public static func automatic(appleSiliconMac: Bool, appleSiliconEngine: Bool, verifiedEngine: String?,
                                 measured: EngineKind?) -> EngineKind {
        guard appleSiliconMac, appleSiliconEngine else { return .intel }
        if let verifiedEngine, !verifiedEngine.isEmpty {
            return verifiedEngine.hasPrefix("arm64-") ? .appleSilicon : .intel
        }
        return measured ?? .intel
    }

    public static func resolve(game: EngineChoice, general: EngineChoice, appleSiliconMac: Bool, appleSiliconEngine: Bool,
                               verifiedEngine: String?, measured: EngineKind?, program32Bit: Bool = false) -> EngineKind {
        if program32Bit { return .intel }
        let choice = game != .automatic ? game : general
        switch choice {
        case .intel: return .intel
        case .appleSilicon: return appleSiliconMac && appleSiliconEngine ? .appleSilicon : .intel
        case .automatic:
            return automatic(appleSiliconMac: appleSiliconMac, appleSiliconEngine: appleSiliconEngine,
                             verifiedEngine: verifiedEngine, measured: measured)
        }
    }

    public static func offered(appleSiliconMac: Bool) -> [EngineChoice] {
        appleSiliconMac ? [.automatic, .appleSilicon, .intel] : [.intel]
    }
}

public enum VulkanDriver: String, CaseIterable, Sendable {
    case kosmicKrisp, moltenVK

    public static let gameDefaultsKey = "gameVulkanDrivers"
    public static let kosmicKrispMinimumMacOS = 26

    public var fileName: String { self == .kosmicKrisp ? "kosmickrisp_icd.json" : "moltenvk_icd.json" }
    public var displayName: String { self == .kosmicKrisp ? "KosmicKrisp" : "MoltenVK" }

    public static func driverFile(_ driver: VulkanDriver, engineDir: URL) -> URL {
        engineDir.appending(path: "share/vulkan/icd.d/\(driver.fileName)")
    }

    public static func shipped(engineDir: URL) -> [VulkanDriver] {
        allCases.filter { FileManager.default.fileExists(atPath: driverFile($0, engineDir: engineDir).path) }
    }

    public static func game(_ libraryID: String, defaults: UserDefaults) -> VulkanDriver? {
        (defaults.dictionary(forKey: gameDefaultsKey)?[libraryID] as? String).flatMap(VulkanDriver.init(rawValue:))
    }

    public static func setGame(_ libraryID: String, _ driver: VulkanDriver?, defaults: UserDefaults) {
        var all = defaults.dictionary(forKey: gameDefaultsKey) ?? [:]
        all[libraryID] = driver?.rawValue
        defaults.set(all, forKey: gameDefaultsKey)
    }

    public static func automatic(shipped: [VulkanDriver], appleGPU: Bool, macOSMajor: Int) -> VulkanDriver? {
        if shipped.contains(.kosmicKrisp), appleGPU, macOSMajor >= kosmicKrispMinimumMacOS { return .kosmicKrisp }
        return shipped.contains(.moltenVK) ? .moltenVK : shipped.first
    }

    public static func resolve(chosen: VulkanDriver?, shipped: [VulkanDriver], appleGPU: Bool, macOSMajor: Int) -> VulkanDriver? {
        if let chosen, shipped.contains(chosen),
           chosen == .moltenVK || (appleGPU && macOSMajor >= kosmicKrispMinimumMacOS) { return chosen }
        return automatic(shipped: shipped, appleGPU: appleGPU, macOSMajor: macOSMajor)
    }

    public static func environment(_ driver: VulkanDriver?, engineDir: URL) -> [String: String] {
        guard let driver else { return [:] }
        return ["VK_DRIVER_FILES": driverFile(driver, engineDir: engineDir).path,
                "VK_LOADER_LAYERS_DISABLE": "~implicit~"]
    }

    public static func used(environment: [String: String]) -> VulkanDriver? {
        guard let file = environment["VK_DRIVER_FILES"] else { return nil }
        return allCases.first { file.hasSuffix("/" + $0.fileName) }
    }

    public static func applies(engine: EngineKind, renderer: Renderer?) -> Bool {
        engine == .appleSilicon && (renderer == .dxvk || renderer == .vkd3d)
    }
}
