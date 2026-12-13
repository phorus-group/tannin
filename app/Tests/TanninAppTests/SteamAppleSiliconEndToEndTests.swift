import CoreGraphics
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
        IconFrame.apply(paths: home.paths)
        await model.setUpSteamBottle(for: .appleSilicon, then: game)?.value
        let bottle = try XCTUnwrap(model.steamBottle(for: .appleSilicon), model.logText)
        XCTAssertEqual(bottle.name, "Steam (Apple silicon)")
        XCTAssertEqual(bottle.settings.engineID, manifest.id)
        var running = false
        for _ in 0..<120 where !running {
            running = WineRunner.steamIsRunning(inPrefix: bottle.url)
            if !running { try await Task.sleep(for: .seconds(1)) }
        }
        XCTAssertTrue(running, "Steam did not start in \(bottle.name): \(model.logText)")
        print("e2e: Steam runs in \(bottle.name) on \(bottle.settings.engineID)")
        let log = bottle.driveC.appending(path: "Program Files (x86)/Steam/logs/webhelper.txt")
        func lines(_ part: String) -> Int {
            ((try? String(contentsOf: log, encoding: .utf8)) ?? "").split(whereSeparator: \.isNewline).filter { $0.contains(part) }.count
        }
        var window: CGWindowID?
        for _ in 0..<240 where window == nil || lines("'Sign in to") == 0 {
            window = Self.signInWindow()
            try await Task.sleep(for: .seconds(1))
        }
        XCTAssertNotNil(window, "Steam's sign-in window is not there")
        XCTAssertEqual(Self.signInWindowWidth(), 700, "the sign-in window has the wrong size")
        XCTAssertGreaterThan(lines("'Sign in to"), 0, "the sign-in window has no content")
        let renderers = lines("--type=renderer"), windows = lines("LoginWindow_uid0: Created window")
        try await Task.sleep(for: .seconds(Int(env["TANNIN_E2E_WINDOW_SECONDS"] ?? "") ?? 120))
        XCTAssertNotNil(Self.signInWindow(), "the sign-in window went away")
        XCTAssertEqual(lines("--type=renderer"), renderers, "Steam's renderer died and was started again")
        XCTAssertEqual(lines("LoginWindow_uid0: Created window"), windows, "the sign-in window was made again")
        if let picture = env["TANNIN_E2E_PICTURE"], let window = Self.signInWindow() {
            try Shell.run("/usr/sbin/screencapture", ["-x", "-o", "-l", String(window), picture])
        }
        let folders = try String(contentsOf: bottle.driveC.appending(path: "Program Files (x86)/Steam/steamapps/libraryfolders.vdf"), encoding: .utf8)
        XCTAssertTrue(folders.contains(home.steamRoot.standardizedFileURL.path.replacingOccurrences(of: "/", with: "\\\\")), folders)
        let engine = try XCTUnwrap(model.engine(for: bottle))
        try await WineRunner(paths: home.paths, engine: engine, bottle: bottle).stopSteam()
        XCTAssertNil(Self.signInWindow())
        model.startSteamWindow(bottle)
        for _ in 0..<240 where Self.signInWindow() == nil { try await Task.sleep(for: .seconds(1)) }
        XCTAssertEqual(Self.signInWindowWidth(), 700, "Steam's window did not come back after Steam was quit")
        try await Task.sleep(for: .seconds(20))
        if let picture = env["TANNIN_E2E_PICTURE"], let window = Self.signInWindow() {
            try Shell.run("/usr/sbin/screencapture", ["-x", "-o", "-l", String(window), picture + "-again.png"])
        }
        XCTAssertEqual(model.vulkanDriver(for: 620), .kosmicKrisp)
        let runner = WineRunner(paths: home.paths, engine: engine, bottle: bottle)
        let result = try await runner.start(URL(fileURLWithPath: program), renderer: .dxvk,
                                            extraEnvironment: model.vulkanEnvironment(for: 620, engine: engine))
        let output = try String(contentsOf: result.log, encoding: .utf8)
        print("e2e: log \(result.log.path)")
        XCTAssertTrue(output.hasPrefix("# tannin \(engine.id) bottle=\(bottle.name) renderer=dxvk vulkan=KosmicKrisp"), String(output.prefix(200)))
        XCTAssertTrue(output.contains("Found device: Apple"), "no Vulkan device in the log")
        XCTAssertTrue(output.contains("KosmicKrisp"), "the device is not KosmicKrisp")
        XCTAssertTrue(output.contains("presented 120 frames"), "the program did not draw")
        _ = try? await runner.stopSteam()
        if let keep = env["TANNIN_E2E_KEEP"] {
            try? FileManager.default.removeItem(atPath: keep)
            try FileManager.default.copyItem(at: home.paths.logs, to: URL(fileURLWithPath: keep))
        }
    }

    private static func signIn() -> [String: Any]? {
        let all = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
        return all.first { ($0[kCGWindowName as String] as? String) == "Sign in to Steam" }
    }

    private static func signInWindow() -> CGWindowID? { signIn()?[kCGWindowNumber as String] as? CGWindowID }

    private static func signInWindowWidth() -> Double? { (signIn()?[kCGWindowBounds as String] as? [String: Double])?["Width"] }
}
