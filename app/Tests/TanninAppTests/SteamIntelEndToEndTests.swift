import XCTest
@testable import TanninKit
@testable import TanninApp

final class SteamIntelEndToEndTests: XCTestCase {
    @MainActor
    func testTheIntelSteamBottleStartsSteam() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let folder = env["TANNIN_E2E_INTEL_ENGINE"], let seconds = env["TANNIN_E2E_WINDOW_SECONDS"].flatMap({ Int($0) }) else {
            throw XCTSkip("set TANNIN_E2E_INTEL_ENGINE and TANNIN_E2E_WINDOW_SECONDS to run it")
        }
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let source = URL(fileURLWithPath: folder)
        let manifest = try EngineManifest.load(from: source.appending(path: "manifest.json"))
        try FileManager.default.createDirectory(at: home.paths.engine(manifest.id).deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: source, to: home.paths.engine(manifest.id))
        let suite = "\(env["TANNIN_DEFAULTS"] ?? "tannin-tests")-e2e-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = home.model()
        model.settingsDefaults = defaults
        model.setupDefaults = defaults
        model.engine = InstalledEngine(manifest: manifest, root: home.paths.engine(manifest.id))
        model.reloadLibrary()
        let game = try XCTUnwrap(model.game(620))
        try FileManager.default.removeItem(at: home.bottle.url)
        model.reloadBottles()
        IconFrame.apply(paths: home.paths)
        await model.setUpSteamBottle(for: .intel, then: game)?.value
        let bottle = try XCTUnwrap(model.bottles.first { $0.settings.engineID == manifest.id }, model.logText)
        var running = false
        for _ in 0..<120 where !running {
            running = WineRunner.steamIsRunning(inPrefix: bottle.url)
            if !running { try await Task.sleep(for: .seconds(1)) }
        }
        XCTAssertTrue(running, "Steam did not start: \(model.logText)")
        try await Task.sleep(for: .seconds(seconds))
        if let keep = env["TANNIN_E2E_KEEP"] {
            try? FileManager.default.removeItem(atPath: keep)
            try FileManager.default.copyItem(at: home.paths.logs, to: URL(fileURLWithPath: keep))
            try? FileManager.default.copyItem(at: bottle.driveC.appending(path: "Program Files (x86)/Steam/logs"), to: URL(fileURLWithPath: keep + "/steam"))
        }
        let engine = try XCTUnwrap(model.engine(for: bottle))
        let runner = WineRunner(paths: home.paths, engine: engine, bottle: bottle)
        try await runner.stopSteam()
        _ = try? runner.kill()
    }
}
