import XCTest
@testable import TanninKit
@testable import TanninApp

final class SteamAppleSiliconEndToEndTests: XCTestCase {
    @MainActor
    func testTheAppleSiliconSteamBottleStartsSteamAndAGameDrawsWithKosmicKrisp() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let client = env["TANNIN_E2E_STEAM"], let manifestPath = env["TANNIN_E2E_ARM64_MANIFEST"],
              let program = env["TANNIN_E2E_PROGRAM"] else {
            throw XCTSkip("set TANNIN_E2E_STEAM, TANNIN_E2E_ARM64_MANIFEST and TANNIN_E2E_PROGRAM to run it")
        }
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try SteamSeed.copyClient(from: URL(fileURLWithPath: client), to: home.steamRoot)
        try home.install(appid: 620)
        let manifest = try EngineManifest.load(from: URL(fileURLWithPath: manifestPath))
        let suite = "\(env["TANNIN_DEFAULTS"] ?? "tannin-tests")-e2e-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = home.model()
        model.settingsDefaults = defaults
        model.setupDefaults = defaults
        model.appleSiliconMac = true
        model.bundledARM64ManifestURL = URL(fileURLWithPath: manifestPath)
        model.reloadLibrary()
        model.setEngineChoice(.appleSilicon, for: 620)
        let game = try XCTUnwrap(model.game(620))
        XCTAssertNil(model.play(game, withFriends: false))
        XCTAssertEqual(model.engineSetupAsk?.appid, 620)
        await model.setUpSteamBottle(for: .appleSilicon, then: game)?.value
        let bottle = try XCTUnwrap(model.steamBottle(for: .appleSilicon), model.logText)
        XCTAssertEqual(bottle.name, "Steam (Apple Silicon)")
        XCTAssertEqual(bottle.settings.engineID, manifest.id)
        var running = false
        for _ in 0..<120 where !running {
            running = WineRunner.steamIsRunning(inPrefix: bottle.url)
            if !running { try await Task.sleep(for: .seconds(1)) }
        }
        XCTAssertTrue(running, "Steam did not start in \(bottle.name): \(model.logText)")
        print("e2e: Steam runs in \(bottle.name) on \(bottle.settings.engineID)")
        var helper = false
        for _ in 0..<120 where !helper {
            helper = ProcessTable.processes(ofPrefix: bottle.url).contains {
                ProcessTable.commandLineAndEnvironment(of: $0)?.arguments.joined(separator: " ").contains("steamwebhelper") == true
            }
            if !helper { try await Task.sleep(for: .seconds(1)) }
        }
        print("e2e: steamwebhelper running: \(helper)")
        let engine = try XCTUnwrap(model.engine(for: bottle))
        XCTAssertEqual(model.vulkanDriver(for: 620), .kosmicKrisp)
        let runner = WineRunner(paths: home.paths, engine: engine, bottle: bottle)
        let result = try await runner.start(URL(fileURLWithPath: program), renderer: .dxvk,
                                            extraEnvironment: model.vulkanEnvironment(for: 620, engine: engine))
        let log = try String(contentsOf: result.log, encoding: .utf8)
        print("e2e: log \(result.log.path)")
        XCTAssertTrue(log.hasPrefix("# tannin \(engine.id) bottle=\(bottle.name) renderer=dxvk vulkan=KosmicKrisp"), String(log.prefix(200)))
        XCTAssertTrue(log.contains("Found device: Apple"), "no Vulkan device in the log")
        XCTAssertTrue(log.contains("KosmicKrisp"), "the device is not KosmicKrisp")
        XCTAssertTrue(log.contains("presented 120 frames"), "the program did not draw")
        _ = try? await runner.stopSteam()
        if let keep = env["TANNIN_E2E_KEEP"] {
            try? FileManager.default.removeItem(atPath: keep)
            try FileManager.default.copyItem(at: home.paths.logs, to: URL(fileURLWithPath: keep))
        }
    }
}
