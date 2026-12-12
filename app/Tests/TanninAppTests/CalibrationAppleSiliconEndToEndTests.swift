import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationAppleSiliconEndToEndTests: XCTestCase {
    @MainActor
    func testCalibrationOnTheAppleSiliconEngineMeasuresAGameAndTheSwitchFollows() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let client = env["TANNIN_E2E_STEAM"], let manifestPath = env["TANNIN_E2E_ARM64_MANIFEST"], let folder = env["TANNIN_E2E_GAME"],
              let appid = env["TANNIN_E2E_GAME_APPID"].flatMap({ Int($0) }), let program = env["TANNIN_E2E_GAME_PROGRAM"] else {
            throw XCTSkip("set TANNIN_E2E_STEAM, TANNIN_E2E_ARM64_MANIFEST, TANNIN_E2E_GAME, TANNIN_E2E_GAME_APPID and TANNIN_E2E_GAME_PROGRAM to run it")
        }
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try SteamSeed.copyClient(from: URL(fileURLWithPath: client), to: home.steamRoot)
        let installdir = URL(fileURLWithPath: folder).lastPathComponent
        try home.install(appid: appid, name: "testgame", installdir: installdir)
        let game = home.steamapps.appending(path: "common/\(installdir)")
        try FileManager.default.removeItem(at: game)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: folder), to: game)
        let suite = "\(env["TANNIN_DEFAULTS"] ?? "tannin-tests")-e2e-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = home.model()
        model.settingsDefaults = defaults
        model.setupDefaults = defaults
        model.appleSiliconMac = true
        model.bundledARM64ManifestURL = URL(fileURLWithPath: manifestPath)
        model.reloadLibrary()
        model.setEngineChoice(.appleSilicon, for: appid)
        await model.setUpSteamBottle(for: .appleSilicon, then: try XCTUnwrap(model.game(appid)))?.value
        let bottle = try XCTUnwrap(model.steamBottle(for: .appleSilicon), model.logText)
        let engine = try XCTUnwrap(model.engine(for: bottle))
        let runner = WineRunner(paths: home.paths, engine: engine, bottle: bottle)
        for _ in 0..<60 where !runner.steamIsRunning() { try await Task.sleep(for: .seconds(1)) }
        try await runner.stopSteam()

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
