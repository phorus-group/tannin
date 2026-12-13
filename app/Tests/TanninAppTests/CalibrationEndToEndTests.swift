import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationEndToEndTests: XCTestCase {
    @MainActor
    func testCalibrationOnTheAppleSiliconEngineMeasuresAGameAndTheSwitchFollows() async throws {
        guard let manifestPath = ProcessInfo.processInfo.environment["TANNIN_E2E_ARM64_MANIFEST"] else {
            throw XCTSkip("set TANNIN_E2E_ARM64_MANIFEST to run it")
        }
        try await calibrates(.appleSilicon) { model, _ in
            model.appleSiliconMac = true
            model.bundledARM64ManifestURL = URL(fileURLWithPath: manifestPath)
        }
    }

    @MainActor
    func testCalibrationOnTheIntelEngineMeasuresAGameAndTheSwitchFollows() async throws {
        guard let folder = ProcessInfo.processInfo.environment["TANNIN_E2E_INTEL_ENGINE"] else {
            throw XCTSkip("set TANNIN_E2E_INTEL_ENGINE to run it")
        }
        try await calibrates(.intel) { model, home in
            let source = URL(fileURLWithPath: folder)
            let manifest = try EngineManifest.load(from: source.appending(path: "manifest.json"))
            let root = home.paths.engine(manifest.id)
            try FileManager.default.createDirectory(at: root.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: root)
            model.engine = InstalledEngine(manifest: manifest, root: root)
        }
    }

    @MainActor
    private func calibrates(_ kind: EngineKind, prepare: (AppModel, TestSteamHome) throws -> Void) async throws {
        let env = ProcessInfo.processInfo.environment
        guard let client = env["TANNIN_E2E_STEAM"], let folder = env["TANNIN_E2E_GAME"],
              let appid = env["TANNIN_E2E_GAME_APPID"].flatMap({ Int($0) }), let program = env["TANNIN_E2E_GAME_PROGRAM"] else {
            throw XCTSkip("set TANNIN_E2E_STEAM, TANNIN_E2E_GAME, TANNIN_E2E_GAME_APPID and TANNIN_E2E_GAME_PROGRAM to run it")
        }
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let suite = "\(env["TANNIN_DEFAULTS"] ?? "tannin-tests")-e2e-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = home.model()
        model.settingsDefaults = defaults
        model.setupDefaults = defaults
        try prepare(model, home)
        try SteamSeed.copyClient(from: URL(fileURLWithPath: client), to: home.steamRoot)
        let installdir = URL(fileURLWithPath: folder).lastPathComponent
        let game = home.steamapps.appending(path: "common/\(installdir)")
        func installGame() throws {
            try home.install(appid: appid, name: "testgame", installdir: installdir)
            try FileManager.default.removeItem(at: game)
            try FileManager.default.copyItem(at: URL(fileURLWithPath: folder), to: game)
        }
        try installGame()
        model.reloadLibrary()
        model.setEngineChoice(kind == .intel ? .intel : .appleSilicon, for: appid)
        IconFrame.apply(paths: home.paths)
        let entry = try XCTUnwrap(model.game(appid))
        if kind == .intel {
            try FileManager.default.removeItem(at: home.bottle.url)
            model.reloadBottles()
        }
        await model.setUpSteamBottle(for: kind, then: entry)?.value
        let bottle = try XCTUnwrap(model.steamBottle(for: kind), model.logText)
        let engine = try XCTUnwrap(model.engine(for: bottle))
        let runner = WineRunner(paths: home.paths, engine: engine, bottle: bottle)
        for _ in 0..<60 where !runner.steamIsRunning() { try await Task.sleep(for: .seconds(1)) }
        try await runner.stopSteam()
        if kind == .intel {
            try installGame()
            model.reloadLibrary()
        }

        XCTAssertTrue(model.upscalingApplies(appid), "the page of the game has no upscaling switch")
        let id = PlayLink.Target.steam(appid: appid).libraryID
        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        var launch = model.upscalingEnvironment(try XCTUnwrap(model.game(appid)), in: try Bottle.load(bottle.url), withFriends: false, defaults: defaults)
        XCTAssertTrue(MetalFXUpscaling.measures(appid: appid, environment: launch), "\(launch)")
        launch["SteamAppId"] = String(appid)
        let exe = game.appending(path: program)
        let run = Task.detached { [launch] in
            _ = try? await runner.start(exe, extraEnvironment: launch, workingDirectory: exe.deletingLastPathComponent())
        }
        var status: MetalFXUpscaling.CalibrationStatus?
        for _ in 0..<600 where status?.phase != .done && status?.phase != .stopped {
            try await Task.sleep(for: .seconds(1))
            status = MetalFXUpscaling.status(appid: appid, bottle: bottle.url)
        }
        print("e2e: \(status.map { "\($0.phase) \(String(describing: $0.decision))" } ?? "no status")")
        XCTAssertEqual(status?.phase, .done)
        model.collectUpscaling(appid, defaults: defaults)
        let result = try XCTUnwrap(MetalFXUpscaling.gameDetails(id, defaults: defaults))
        print("e2e: \(result.input) to \(result.output ?? "?"), \(result.with ?? 0) with, \(result.without ?? 0) without, on \(String(describing: result.turnedOn)) engine \(result.engine ?? "")")
        XCTAssertFalse(MetalFXUpscaling.isCalibrating(id, defaults: defaults))
        XCTAssertEqual(model.upscalingOn(appid, defaults: defaults), result.turnedOn)
        XCTAssertEqual(result.engine, engine.id)
        let next = model.upscalingEnvironment(try XCTUnwrap(model.game(appid)), in: try Bottle.load(bottle.url), withFriends: false, defaults: defaults)
        XCTAssertEqual(next[MetalFXUpscaling.variable], result.turnedOn == true ? "auto" : nil)
        _ = try? runner.kill()
        await run.value
    }
}
