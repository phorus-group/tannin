import Foundation
import TanninKit

extension AppModel {
    static func arm64EngineManifestURL() -> URL? {
        if let path = ProcessInfo.processInfo.environment["TANNIN_ENGINE_MANIFEST_ARM64"] { return URL(fileURLWithPath: path) }
        return Bundle.main.url(forResource: "engine-manifest-arm64", withExtension: "json")
    }

    var bundledARM64Manifest: EngineManifest? { bundledARM64ManifestURL.flatMap { try? EngineManifest.load(from: $0) } }

    var installedEngines: [InstalledEngine] {
        let blocked = Set(setupDefaults.stringArray(forKey: Self.blockedEnginesKey) ?? [])
            .union(setupDefaults.stringArray(forKey: Self.pendingEnginesKey) ?? [])
        return ((try? EngineStore(paths: paths).installedEngines()) ?? []).filter { $0.isComplete && !blocked.contains($0.id) }
    }

    func installedEngine(_ kind: EngineKind) -> InstalledEngine? {
        let ofKind = installedEngines.filter { EngineKind(manifest: $0.manifest) == kind }
        let bundled = kind == .appleSilicon ? bundledARM64Manifest?.id : bundledManifest?.id
        return EngineStore.defaultEngine(installed: ofKind, bundledID: bundled)
    }

    var appleSiliconEngineAvailable: Bool {
        guard appleSiliconMac else { return false }
        if installedEngine(.appleSilicon) != nil { return true }
        guard let manifest = bundledARM64Manifest else { return false }
        return manifest.runs(onMacOS: EngineManifest.currentMacOS)
    }

    var generalEngineChoice: EngineChoice {
        get {
            let _ = engineChoiceRevision
            return EngineChoice.general(settingsDefaults)
        }
        set {
            settingsDefaults.set(newValue.rawValue, forKey: EngineChoice.defaultsKey)
            engineChoiceRevision += 1
            chooseEngine()
        }
    }

    var generalEngineKind: EngineKind {
        EngineChoice.resolve(game: .automatic, general: generalEngineChoice, appleSiliconMac: appleSiliconMac,
                             appleSiliconEngine: appleSiliconEngineAvailable, verifiedEngine: nil,
                             measured: EngineChoice.measured(settingsDefaults))
    }

    func engineChoice(for appid: Int) -> EngineChoice {
        let _ = engineChoiceRevision
        return EngineChoice.game(PlayLink.Target.steam(appid: appid).libraryID, defaults: settingsDefaults)
    }

    func setEngineChoice(_ choice: EngineChoice, for appid: Int) {
        EngineChoice.setGame(PlayLink.Target.steam(appid: appid).libraryID, choice, defaults: settingsDefaults)
        engineChoiceRevision += 1
    }

    func engineKind(for appid: Int, choice: EngineChoice? = nil) -> EngineKind {
        EngineChoice.resolve(game: choice ?? engineChoice(for: appid), general: generalEngineChoice, appleSiliconMac: appleSiliconMac,
                             appleSiliconEngine: appleSiliconEngineAvailable, verifiedEngine: gameDB[appid]?.verified?.engine,
                             measured: EngineChoice.measured(settingsDefaults), program32Bit: is32Bit(appid))
    }

    func programBits(for appid: Int) -> GameProgram.Bits {
        if let cached = programBitsCache[appid] { return cached }
        var executables: [String] = []
        var bits: GameProgram.Bits
        do {
            if let root = steamRoot {
                executables = try SteamAppInfo.read(root.appending(path: "appcache/appinfo.vdf"), only: [appid])[appid]?.windowsLaunchExecutables ?? []
            }
            bits = GameProgram.bits(installFolder: game(appid)?.installed?.installFolder, executables: executables)
        } catch {
            bits = .unknown("Steam's appinfo could not be read: \(error)")
        }
        if case let .unknown(why) = bits, appleSiliconMac {
            Task { @MainActor in
                self.appendLog("note: could not read whether game \(appid) is 32-bit, Apple silicon engine left available: \(why)")
            }
        }
        programBitsCache[appid] = bits
        return bits
    }

    func is32Bit(_ appid: Int) -> Bool { appleSiliconMac && programBits(for: appid) == .bits32 }

    var firstSteamEngineKind: EngineKind? {
        guard let bottle = steamBottle else { return nil }
        return engine(for: bottle).map { EngineKind(manifest: $0.manifest) } ?? Self.engineKind(of: bottle)
    }

    func steamBottleName(for kind: EngineKind) -> String {
        EngineKind.steamBottleName(for: kind, first: firstSteamEngineKind)
    }

    func steamBottle(for kind: EngineKind) -> Bottle? {
        if let bottle = bottles.first(where: { $0.name == steamBottleName(for: kind) }), Self.engineKind(of: bottle) == kind { return bottle }
        let other = EngineKind.allCases.first { $0 != kind }
        return bottles.first { $0.name == EngineKind.steamBottleName(for: kind, first: other) && Self.engineKind(of: $0) == kind }
    }

    static func engineKind(of bottle: Bottle) -> EngineKind { bottle.settings.engineID.hasPrefix("arm64-") ? .appleSilicon : .intel }

    var steamBottles: [Bottle] {
        EngineKind.allCases.compactMap { steamBottle(for: $0) }
    }

    enum SteamInstall: String { case missing, settingUp, installed, running }

    var steamEngineKinds: [EngineKind] { appleSiliconMac ? [.intel, .appleSilicon] : [.intel] }

    func steamInstall(for kind: EngineKind) -> SteamInstall {
        if engineBottleSetup == kind { return .settingUp }
        guard let bottle = steamBottle(for: kind),
              FileManager.default.fileExists(atPath: bottle.driveC.appending(path: SteamPlay.steamPath).path) else { return .missing }
        return runningSteam?.name == bottle.name ? .running : .installed
    }

    func vulkanChoice(for appid: Int) -> VulkanDriver? {
        let _ = engineChoiceRevision
        return VulkanDriver.game(PlayLink.Target.steam(appid: appid).libraryID, defaults: settingsDefaults)
    }

    func setVulkanChoice(_ driver: VulkanDriver?, for appid: Int) {
        VulkanDriver.setGame(PlayLink.Target.steam(appid: appid).libraryID, driver, defaults: settingsDefaults)
        engineChoiceRevision += 1
    }

    func gameEngine(for appid: Int) -> InstalledEngine? {
        let kind = engineKind(for: appid)
        if let bottle = steamBottle(for: kind), let engine = engine(for: bottle) { return engine }
        return installedEngine(kind)
    }

    func vulkanDriver(for appid: Int) -> VulkanDriver? {
        guard let engine = gameEngine(for: appid) else { return nil }
        return VulkanDriver.resolve(chosen: vulkanChoice(for: appid), shipped: VulkanDriver.shipped(engineDir: engine.engineDir),
                                    appleGPU: Renderer.hostHasAppleGPU, macOSMajor: Renderer.hostMacOSMajor)
    }

    func vulkanEnvironment(for appid: Int, engine: InstalledEngine) -> [String: String] {
        let driver = VulkanDriver.resolve(chosen: vulkanChoice(for: appid), shipped: VulkanDriver.shipped(engineDir: engine.engineDir),
                                          appleGPU: Renderer.hostHasAppleGPU, macOSMajor: Renderer.hostMacOSMajor)
        return VulkanDriver.environment(driver, engineDir: engine.engineDir)
    }

    func gameRenderer(_ appid: Int, kind: EngineKind) -> Renderer? {
        guard let bottle = steamBottle(for: kind) ?? steamBottle else { return gameDB[appid]?.effectiveRenderer() }
        guard let engine = steamBottle(for: kind).flatMap({ engine(for: $0) }) ?? installedEngine(kind) else {
            return Renderer(rawValue: playRenderer(appid, in: bottle))
        }
        let wanted = bottle.settings.rendererExplicit ? nil : gameDB[appid]?.effectiveRenderer()
        if let wanted, wanted.unavailableReason(in: engine) == nil { return wanted }
        let own = bottle.settings.renderer
        return own.unavailableReason(in: engine) == nil ? own : Renderer.defaultMode(for: engine)
    }

    func showsVulkanChoice(_ appid: Int) -> Bool {
        let kind = engineKind(for: appid)
        return VulkanDriver.applies(engine: kind, renderer: gameRenderer(appid, kind: kind))
    }

    func engineName(_ kind: EngineKind) -> String {
        T(kind == .appleSilicon ? "engine.choice.appleSilicon" : "engine.choice.intel")
    }

    @discardableResult
    func setUpSteamBottle(for kind: EngineKind, then game: LibraryGame) -> Task<Void, Never>? {
        guard engineBottleSetup == nil else { return nil }
        engineBottleSetup = kind
        askForDocuments?()
        let name = steamBottleName(for: kind)
        let first = steamRoot
        let paths = paths
        return Task {
            defer { engineBottleSetup = nil }
            do {
                let engine: InstalledEngine
                let bundled = kind == .appleSilicon ? bundledARM64Manifest : bundledManifest
                if let installed = installedEngine(kind), bundled.map({ EngineUpgrade.isNewer($0.id, than: installed.id) }) != true {
                    engine = installed
                } else {
                    guard let manifest = bundled else {
                        throw TanninError.missing("the \(engineName(kind)) engine")
                    }
                    engine = try await EngineStore(paths: paths).install(manifest)
                }
                let bottle = try await BottleStore(paths: paths).create(name: name, engine: engine)
                var recipe = try Self.recipe("steam", paths: paths)
                if engine.manifest.isNativeARM64, let first {
                    try SteamSeed.copyClient(from: first, to: bottle.driveC.appending(path: "Program Files (x86)/Steam"))
                    recipe = SteamSeed.recipeWithoutInstaller(recipe)
                }
                var runner = RecipeRunner(paths: paths, engine: engine, bottle: bottle)
                for note in try await runner.apply(recipe, log: { line in
                    Task { @MainActor in self.appendLog(line) }
                }) { appendLog("note: \(note)") }
                if let first, let root = SteamLibrary.steamRoot(of: runner.bottle) {
                    try SteamLibrary.addLibraryFolder(first, to: root)
                }
                reloadBottles()
                if let created = bottles.first(where: { $0.name == name }) {
                    startSteamWindow(created)
                    engineBottleReady = game.appid
                }
            } catch {
                appendLog("error: the Steam bottle for the \(engineName(kind)) engine was not set up: \(error.localizedDescription)")
                alert = AppAlert(title: T("game.engine.setup.failed", engineName(kind)), message: Self.problemText(error))
            }
        }
    }
}
