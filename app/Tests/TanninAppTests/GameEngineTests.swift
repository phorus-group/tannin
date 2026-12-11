import XCTest
@testable import TanninKit
@testable import TanninApp

final class GameEngineTests: XCTestCase {
    @MainActor
    private func setup() throws -> (TestSteamHome, AppModel, UserDefaults, String) {
        let home = try TestSteamHome()
        try home.install(appid: 620)
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"] ?? "tannin-tests")-game-engine-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let model = home.model()
        model.settingsDefaults = defaults
        model.setupDefaults = defaults
        model.appleSiliconMac = true
        model.bundledARM64ManifestURL = nil
        model.reloadLibrary()
        return (home, model, defaults, suite)
    }

    @MainActor
    func testAGameSetToTheAppleSiliconEngineAsksToSetUpItsOwnSteamBottle() throws {
        let (home, model, defaults, suite) = try setup()
        defer { home.tearDown(); defaults.removePersistentDomain(forName: suite) }
        try home.installARM64Engine()
        let game = try XCTUnwrap(model.game(620))
        XCTAssertEqual(model.engineKind(for: 620), .intel)
        model.setEngineChoice(.appleSilicon, for: 620)
        XCTAssertEqual(model.engineKind(for: 620), .appleSilicon)
        XCTAssertNil(model.play(game, withFriends: false))
        XCTAssertEqual(model.engineSetupAsk?.appid, 620)
        XCTAssertNil(model.startingGame)
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, home.engine.id)
    }

    @MainActor
    func testAnAppleSiliconChoiceWithoutAnAppleSiliconEngineStaysOnIntel() throws {
        let (home, model, defaults, suite) = try setup()
        defer { home.tearDown(); defaults.removePersistentDomain(forName: suite) }
        model.setEngineChoice(.appleSilicon, for: 620)
        XCTAssertFalse(model.appleSiliconEngineAvailable)
        XCTAssertEqual(model.engineKind(for: 620), .intel)
        model.appleSiliconMac = false
        try home.installARM64Engine()
        XCTAssertEqual(model.engineKind(for: 620), .intel)
    }

    @MainActor
    func testAGameOnTheAppleSiliconEngineStartsInItsSteamBottleWithTheChosenVulkanDriver() async throws {
        let (home, model, defaults, suite) = try setup()
        defer { home.tearDown(); defaults.removePersistentDomain(forName: suite) }
        let arm = try home.installARM64Engine()
        var settings = BottleSettings(name: "Steam (Apple Silicon)", engineID: arm.id)
        settings.renderer = .dxvk
        settings.pins = [Pin(name: "Steam", path: SteamPlay.steamPath)]
        let second = Bottle(url: home.paths.bottle("Steam (Apple Silicon)"), settings: settings)
        try FileManager.default.createDirectory(at: second.url, withIntermediateDirectories: true)
        try second.save()
        let steam = second.driveC.appending(path: SteamPlay.steamPath)
        try FileManager.default.createDirectory(at: steam.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/bin/sleep"), to: steam)
        try Shell.run("/usr/bin/codesign", ["--force", "--sign", "-", steam.path])
        try "\"ActiveUser\"=dword:00000001\n".write(to: second.url.appending(path: "user.reg"), atomically: true, encoding: .utf8)
        let bin = arm.engineDir.appending(path: "bin")
        let script = "#!/bin/sh\ncase \"$1\" in\n*[Ss]team.exe) [ \"$2\" = -shutdown ] || exec \"$1\" 60 ;;\nesac\nexit 0\n"
        let helper = home.root.appending(path: "helper/\(WineLoaderHelper.bundleName)/Contents/MacOS/wine")
        for file in [helper, bin.appending(path: "wineserver")] {
            try? FileManager.default.removeItem(at: file)
            try script.write(to: file, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        }
        setenv(WineLoaderHelper.environmentKey, helper.path, 1)
        defer { unsetenv(WineLoaderHelper.environmentKey) }
        defer { _ = ProcessTable.terminate(ProcessTable.processes(ofPrefix: second.url)) }
        model.reloadBottles()
        model.setEngineChoice(.appleSilicon, for: 620)
        model.setVulkanChoice(.moltenVK, for: 620)
        XCTAssertEqual(model.steamBottle(for: .appleSilicon)?.name, "Steam (Apple Silicon)")
        XCTAssertTrue(model.showsVulkanChoice(620))
        XCTAssertEqual(model.vulkanDriver(for: 620), .moltenVK)
        let game = try XCTUnwrap(model.game(620))
        XCTAssertNotNil(model.play(game, withFriends: false))
        let runner = WineRunner(paths: home.paths, engine: arm, bottle: second)
        var env: [String: String]?
        for _ in 0..<100 where env == nil {
            env = runner.runningSteamEnvironment()
            if env == nil { try await Task.sleep(for: .milliseconds(100)) }
        }
        XCTAssertEqual(env?["VK_DRIVER_FILES"], arm.engineDir.appending(path: "share/vulkan/icd.d/moltenvk_icd.json").path)
        XCTAssertEqual(env?["VK_LOADER_LAYERS_DISABLE"], "~implicit~")
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.engineID, home.engine.id)
    }

    @MainActor
    func testTheReportAndTheDetailsNameTheEngineAndTheVulkanDriver() throws {
        let (home, model, defaults, suite) = try setup()
        defer { home.tearDown(); defaults.removePersistentDomain(forName: suite) }
        let arm = try home.installARM64Engine()
        var settings = BottleSettings(name: "Steam (Apple Silicon)", engineID: arm.id)
        settings.renderer = .dxvk
        try FileManager.default.createDirectory(at: home.paths.bottle("Steam (Apple Silicon)"), withIntermediateDirectories: true)
        try Bottle(url: home.paths.bottle("Steam (Apple Silicon)"), settings: settings).save()
        model.reloadBottles()
        model.setEngineChoice(.appleSilicon, for: 620)
        var opened: [URL] = []
        model.openInBrowser = { opened.append($0) }
        model.reportResult(try XCTUnwrap(model.game(620)))
        let items = URLComponents(url: try XCTUnwrap(opened.first), resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first { $0.name == "engine" }?.value, arm.id)
        XCTAssertTrue(items.first { $0.name == "settings" }?.value?.hasSuffix("Vulkan driver KosmicKrisp") == true,
                      "\(items.first { $0.name == "settings" }?.value ?? "")")
        XCTAssertEqual(model.engineName(model.engineKind(for: 620)), "Apple Silicon")
    }
}
