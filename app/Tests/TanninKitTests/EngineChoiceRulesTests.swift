import XCTest
@testable import TanninKit

final class EngineChoiceRulesTests: XCTestCase {
    private func defaults() throws -> (UserDefaults, String) {
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"] ?? "tannin-tests")-engine-choice-\(UUID().uuidString)"
        return (try XCTUnwrap(UserDefaults(suiteName: suite)), suite)
    }

    func testAutomaticKeepsTheIntelEngineUntilTheDataOrAMeasurementSaysOtherwise() {
        XCTAssertEqual(EngineChoice.automatic(appleSiliconMac: true, appleSiliconEngine: true, verifiedEngine: nil, measured: nil), .intel)
        XCTAssertEqual(EngineChoice.automatic(appleSiliconMac: true, appleSiliconEngine: true, verifiedEngine: "arm64-r24", measured: nil), .appleSilicon)
        XCTAssertEqual(EngineChoice.automatic(appleSiliconMac: true, appleSiliconEngine: true, verifiedEngine: "x64-r29", measured: .appleSilicon), .intel)
        XCTAssertEqual(EngineChoice.automatic(appleSiliconMac: true, appleSiliconEngine: true, verifiedEngine: nil, measured: .appleSilicon), .appleSilicon)
        XCTAssertEqual(EngineChoice.automatic(appleSiliconMac: true, appleSiliconEngine: false, verifiedEngine: "arm64-r24", measured: .appleSilicon), .intel)
        XCTAssertEqual(EngineChoice.automatic(appleSiliconMac: false, appleSiliconEngine: true, verifiedEngine: "arm64-r24", measured: .appleSilicon), .intel)
    }

    func testTheGamesChoiceWinsOverTheGeneralOneAndAnEngineThatCannotRunFallsBackToIntel() {
        XCTAssertEqual(EngineChoice.resolve(game: .appleSilicon, general: .intel, appleSiliconMac: true, appleSiliconEngine: true,
                                            verifiedEngine: nil, measured: nil), .appleSilicon)
        XCTAssertEqual(EngineChoice.resolve(game: .automatic, general: .appleSilicon, appleSiliconMac: true, appleSiliconEngine: true,
                                            verifiedEngine: "x64-r29", measured: nil), .appleSilicon)
        XCTAssertEqual(EngineChoice.resolve(game: .intel, general: .appleSilicon, appleSiliconMac: true, appleSiliconEngine: true,
                                            verifiedEngine: "arm64-r24", measured: nil), .intel)
        XCTAssertEqual(EngineChoice.resolve(game: .appleSilicon, general: .automatic, appleSiliconMac: false, appleSiliconEngine: true,
                                            verifiedEngine: nil, measured: nil), .intel)
        XCTAssertEqual(EngineChoice.resolve(game: .appleSilicon, general: .automatic, appleSiliconMac: true, appleSiliconEngine: false,
                                            verifiedEngine: nil, measured: nil), .intel)
    }

    func testAnIntelMacIsOfferedTheIntelEngineOnly() {
        XCTAssertEqual(EngineChoice.offered(appleSiliconMac: false), [.intel])
        XCTAssertEqual(EngineChoice.offered(appleSiliconMac: true), [.automatic, .appleSilicon, .intel])
    }

    func testChoicesAreKeptPerGameAndAutomaticRemovesTheGamesEntry() throws {
        let (d, suite) = try defaults()
        defer { d.removePersistentDomain(forName: suite) }
        XCTAssertEqual(EngineChoice.general(d), .automatic)
        d.set("appleSilicon", forKey: EngineChoice.defaultsKey)
        XCTAssertEqual(EngineChoice.general(d), .appleSilicon)
        EngineChoice.setGame("steam:620", .intel, defaults: d)
        XCTAssertEqual(EngineChoice.game("steam:620", defaults: d), .intel)
        XCTAssertEqual(EngineChoice.game("steam:570", defaults: d), .automatic)
        EngineChoice.setGame("steam:620", .automatic, defaults: d)
        XCTAssertNil(d.dictionary(forKey: EngineChoice.gameDefaultsKey)?["steam:620"])
        VulkanDriver.setGame("steam:620", .moltenVK, defaults: d)
        XCTAssertEqual(VulkanDriver.game("steam:620", defaults: d), .moltenVK)
        VulkanDriver.setGame("steam:620", nil, defaults: d)
        XCTAssertNil(VulkanDriver.game("steam:620", defaults: d))
    }

    func testTheSecondSteamBottleIsNamedAfterItsEngine() {
        XCTAssertEqual(EngineKind.steamBottleName(for: .intel, first: .intel), "Steam")
        XCTAssertEqual(EngineKind.steamBottleName(for: .appleSilicon, first: .intel), "Steam (Apple Silicon)")
        XCTAssertEqual(EngineKind.steamBottleName(for: .intel, first: .appleSilicon), "Steam (Intel)")
        XCTAssertEqual(EngineKind.steamBottleName(for: .appleSilicon, first: nil), "Steam")
    }

    func testAutomaticPicksKosmicKrispWhereItRunsAndMoltenVKElsewhere() {
        let both: [VulkanDriver] = [.kosmicKrisp, .moltenVK]
        XCTAssertEqual(VulkanDriver.automatic(shipped: both, appleGPU: true, macOSMajor: 27), .kosmicKrisp)
        XCTAssertEqual(VulkanDriver.automatic(shipped: both, appleGPU: true, macOSMajor: 25), .moltenVK)
        XCTAssertEqual(VulkanDriver.automatic(shipped: both, appleGPU: false, macOSMajor: 27), .moltenVK)
        XCTAssertEqual(VulkanDriver.automatic(shipped: [.moltenVK], appleGPU: true, macOSMajor: 27), .moltenVK)
        XCTAssertNil(VulkanDriver.automatic(shipped: [], appleGPU: true, macOSMajor: 27))
    }

    func testAChosenDriverIsUsedOnlyWhereTheEngineShipsItAndItCanRun() {
        let both: [VulkanDriver] = [.kosmicKrisp, .moltenVK]
        XCTAssertEqual(VulkanDriver.resolve(chosen: .moltenVK, shipped: both, appleGPU: true, macOSMajor: 27), .moltenVK)
        XCTAssertEqual(VulkanDriver.resolve(chosen: .kosmicKrisp, shipped: both, appleGPU: true, macOSMajor: 25), .moltenVK)
        XCTAssertEqual(VulkanDriver.resolve(chosen: .kosmicKrisp, shipped: [.moltenVK], appleGPU: true, macOSMajor: 27), .moltenVK)
        XCTAssertEqual(VulkanDriver.resolve(chosen: nil, shipped: both, appleGPU: true, macOSMajor: 27), .kosmicKrisp)
    }

    func testTheLaunchNamesTheDriverFileOfTheEngineAndTurnsImplicitLayersOff() throws {
        let engine = FileManager.default.temporaryDirectory.appending(path: "tannin-vulkan-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: engine) }
        XCTAssertEqual(VulkanDriver.shipped(engineDir: engine), [])
        let icd = engine.appending(path: "share/vulkan/icd.d")
        try FileManager.default.createDirectory(at: icd, withIntermediateDirectories: true)
        for name in ["kosmickrisp_icd.json", "moltenvk_icd.json"] { try Data("{}".utf8).write(to: icd.appending(path: name)) }
        XCTAssertEqual(VulkanDriver.shipped(engineDir: engine), [.kosmicKrisp, .moltenVK])
        XCTAssertEqual(VulkanDriver.environment(.moltenVK, engineDir: engine),
                       ["VK_DRIVER_FILES": icd.appending(path: "moltenvk_icd.json").path, "VK_LOADER_LAYERS_DISABLE": "~implicit~"])
        XCTAssertEqual(VulkanDriver.environment(nil, engineDir: engine), [:])
    }

    func testTheDriverChoiceAppliesToVulkanGamesOnTheAppleSiliconEngineOnly() {
        XCTAssertTrue(VulkanDriver.applies(engine: .appleSilicon, renderer: .dxvk))
        XCTAssertTrue(VulkanDriver.applies(engine: .appleSilicon, renderer: .vkd3d))
        XCTAssertFalse(VulkanDriver.applies(engine: .appleSilicon, renderer: .wined3d))
        XCTAssertFalse(VulkanDriver.applies(engine: .intel, renderer: .dxvk))
    }
}

final class VulkanLaunchTests: XCTestCase {
    func testTheLaunchHeaderNamesTheVulkanDriver() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "tannin-header-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let engine = InstalledEngine(manifest: EngineManifest(id: "arm64-r30", displayName: "", arch: "arm64", minMacOS: "14.0", components: [:]), root: root)
        let bottle = Bottle(url: root.appending(path: "bottle"), settings: BottleSettings(name: "b", engineID: engine.id))
        let env = VulkanDriver.environment(.kosmicKrisp, engineDir: engine.engineDir)
        XCTAssertTrue(WineRunner.launchHeader(engine: engine, bottle: bottle, renderer: .dxvk, env: env, args: [])
            .hasPrefix("# tannin arm64-r30 bottle=b renderer=dxvk vulkan=KosmicKrisp\n"))
        XCTAssertTrue(WineRunner.launchHeader(engine: engine, bottle: bottle, renderer: .dxvk, env: [:], args: [])
            .hasPrefix("# tannin arm64-r30 bottle=b renderer=dxvk\n"))
    }

    func testTheGamesDriverStaysOutOfALaunchWhoseBottleSetsItsOwn() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "tannin-plan-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let engine = InstalledEngine(manifest: EngineManifest(id: "arm64-r30", displayName: "", arch: "arm64", minMacOS: "14.0", components: [:]), root: root)
        var settings = BottleSettings(name: "b", engineID: engine.id)
        let vulkan = VulkanDriver.environment(.kosmicKrisp, engineDir: engine.engineDir)
        XCTAssertEqual(SteamPlay.plan(appid: 1, entry: nil, recipe: nil, settings: settings, engine: engine, withFriends: false,
                                      vulkan: vulkan).environment["VK_DRIVER_FILES"], vulkan["VK_DRIVER_FILES"])
        settings.environment["VK_DRIVER_FILES"] = "/x.json"
        XCTAssertEqual(SteamPlay.plan(appid: 1, entry: nil, recipe: nil, settings: settings, engine: engine, withFriends: false,
                                      vulkan: vulkan).environment["VK_DRIVER_FILES"], nil)
    }

    func testTheSecondSteamBottleListsTheFirstBottlesSteamFolder() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "tannin-library-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let first = root.appending(path: "first/drive_c/Program Files (x86)/Steam")
        try FileManager.default.createDirectory(at: first.appending(path: "steamapps"), withIntermediateDirectories: true)
        let bottle = root.appending(path: "second")
        let steam = bottle.appending(path: "drive_c/Program Files (x86)/Steam")
        try FileManager.default.createDirectory(at: steam, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: bottle.appending(path: "dosdevices"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: bottle.appending(path: "dosdevices/z:").path, withDestinationPath: "/")
        try SteamLibrary.addLibraryFolder(first, to: steam)
        XCTAssertEqual(SteamLibrary.libraryFolders(steamRoot: steam, bottleURL: bottle).map(\.path),
                       [steam.standardizedFileURL.path, first.standardizedFileURL.path])
    }
}

final class ARM64WinebootTests: XCTestCase {
    func testWinebootOnTheArm64EngineLeavesOutWineMono() {
        let arm = InstalledEngine(manifest: EngineManifest(id: "arm64-r31", displayName: "", arch: "arm64", minMacOS: "14.0", components: [:]),
                                  root: URL(fileURLWithPath: "/nonexistent"))
        let intel = InstalledEngine(manifest: EngineManifest(id: "x64-r29", displayName: "", arch: "x86_64", minMacOS: "14.0", components: [:]),
                                    root: URL(fileURLWithPath: "/nonexistent"))
        XCTAssertEqual(WineRunner.winebootEnvironment(engine: arm), ["WINEDLLOVERRIDES+": "mscoree="])
        XCTAssertEqual(WineRunner.winebootEnvironment(engine: intel), [:])
    }
}
