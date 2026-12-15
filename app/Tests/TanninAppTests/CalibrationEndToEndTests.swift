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
    func testASecondCalibrationFollowsAChangeInTheGame() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let home = env["TANNIN_E2E_HOME"], let name = env["TANNIN_E2E_BOTTLE"], let program = env["TANNIN_E2E_PROGRAM_FILE"], let rounds = env["TANNIN_E2E_ROUNDS"] else {
            throw XCTSkip("set TANNIN_E2E_HOME, TANNIN_E2E_BOTTLE, TANNIN_E2E_PROGRAM_FILE and TANNIN_E2E_ROUNDS to run it")
        }
        let paths = TanninPaths(home: URL(fileURLWithPath: home))
        let bottle = try Bottle.load(paths.bottles.appending(path: name))
        let engine = try EngineStore(paths: paths).engine(bottle.settings.engineID)
        let runner = WineRunner(paths: paths, engine: engine, bottle: bottle)
        let suite = "\(env["TANNIN_DEFAULTS"] ?? "tannin-tests")-e2e-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let exe = URL(fileURLWithPath: program)
        let game = try XCTUnwrap(MetalFXUpscaling.Game.program(id: "e2e", pin: UUID(), file: exe.lastPathComponent))
        let display = try XCTUnwrap(NSScreen.screens.first)
        let screen = GameScreen(size: PixelSize(Int(display.frame.width * display.backingScaleFactor), Int(display.frame.height * display.backingScaleFactor)),
                                refreshRate: display.maximumFramesPerSecond)
        try FileManager.default.createDirectory(at: MetalFXUpscaling.folder(bottle: bottle.url, game: game), withIntermediateDirectories: true)
        func script(_ path: String?) async throws {
            guard let path else { return }
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/bash")
            process.arguments = [path, name]
            try process.run()
            while process.isRunning { try await Task.sleep(for: .seconds(1)) }
        }
        for (round, line) in rounds.split(separator: "|", omittingEmptySubsequences: false).enumerated() {
            if round > 0 { try await script(env["TANNIN_E2E_BETWEEN"]) }
            var arguments: [String] = [], word = "", quoted = false
            for character in line {
                if character == "\"" { quoted.toggle() } else if character == " " && !quoted { if !word.isEmpty { arguments.append(word) }; word = "" } else { word.append(character) }
            }
            if !word.isEmpty { arguments.append(word) }
            MetalFXUpscaling.startCalibration(game.id, screen: screen, context: .init(engine: engine.id, gpu: "e2e"), defaults: defaults)
            var starts = 0
            while let running = MetalFXUpscaling.running(game.id, defaults: defaults), starts <= screen.steps.count {
                starts += 1
                let rules = MetalFXUpscaling.environment([game], connected: [screen], defaults: defaults, supported: true)
                let run = Task.detached { _ = try? await runner.start(exe, arguments: arguments, extraEnvironment: rules, workingDirectory: exe.deletingLastPathComponent()) }
                try await script(env["TANNIN_E2E_DRIVE"])
                for _ in 0..<300 where MetalFXUpscaling.running(game.id, defaults: defaults)?.steps.count == running.steps.count {
                    try await Task.sleep(for: .seconds(1))
                    MetalFXUpscaling.collect(game, bottle: bottle.url, screens: [screen], defaults: defaults)
                }
                _ = try? runner.kill()
                await run.value
            }
            let done = try XCTUnwrap(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults), "round \(round + 1) has no result after \(starts) starts")
            MetalFXUpscaling.close(game.id, defaults: defaults)
            for step in done.steps { print("e2e: round \(round + 1) \(step.scale.text) \(step.size) scene \(step.scene.map(String.init(describing:)) ?? "-") \(step.fps) fps gpu \(step.gpu) passes \(step.passes)") }
            print("e2e: round \(round + 1) \(done.outcome) \(UpscalingDetailsSheet.sections(done).last?.rows.map { "\($0.0): \($0.1)" }.joined(separator: ", ") ?? "")")
            print("e2e: round \(round + 1) page \(UpscalingSwitch.lines(MetalFXUpscaling.setting(game.id, screen: screen, defaults: defaults), calibration: done, screen: screen, context: done.context, others: false))")
            print("e2e: round \(round + 1) next start \(MetalFXUpscaling.environment([game], connected: [screen], defaults: defaults, supported: true))")
            XCTAssertLessThanOrEqual(done.steps.count, screen.steps.count)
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

        let entryGame = MetalFXUpscaling.Game.steam(appid)
        XCTAssertTrue(model.upscalingApplies(entryGame), "the page of the game has no upscaling switch")
        let screen = try XCTUnwrap(model.gameScreen(entryGame, defaults: defaults))
        MetalFXUpscaling.startCalibration(entryGame.id, screen: screen, context: model.upscalingContext(entryGame), defaults: defaults)
        let exe = game.appending(path: program)
        var starts = 0
        while MetalFXUpscaling.isCalibrating(entryGame.id, defaults: defaults), starts < 6 {
            starts += 1
            let before = MetalFXUpscaling.running(entryGame.id, defaults: defaults)?.steps.count ?? 0
            var launch = model.upscalingEnvironment(entryGame, in: try Bottle.load(bottle.url), defaults: defaults)
            XCTAssertTrue(MetalFXUpscaling.measures(entryGame, environment: launch), "\(launch)")
            launch["SteamAppId"] = String(appid)
            let run = Task.detached { [launch] in
                _ = try? await runner.start(exe, extraEnvironment: launch, workingDirectory: exe.deletingLastPathComponent())
            }
            for _ in 0..<420 where MetalFXUpscaling.running(entryGame.id, defaults: defaults)?.steps.count == before {
                try await Task.sleep(for: .seconds(1))
                model.collectUpscaling(entryGame, defaults: defaults)
            }
            _ = try? runner.kill()
            await run.value
        }
        let result = try XCTUnwrap(MetalFXUpscaling.calibration(entryGame.id, screen: screen, defaults: defaults), "no result after \(starts) starts")
        for step in result.steps {
            print("e2e: \(step.scale.text) \(step.size) scene \(step.scene.map(String.init(describing:)) ?? "-") \(step.fps) fps gpu \(step.gpu) passes \(step.passes) \(step.samples ?? "")")
            XCTAssertGreaterThanOrEqual(step.passes, 5, "the game drew no scene, an error message draws 1 render pass")
        }
        print("e2e: \(result.outcome) limit \(result.limit) engine \(result.context.engine)")
        XCTAssertEqual(result.context.engine, engine.id)
        let next = model.upscalingEnvironment(entryGame, in: try Bottle.load(bottle.url), defaults: defaults)[MetalFXUpscaling.compatdbVariable] ?? ""
        let chosen = try XCTUnwrap(result.chosen)
        XCTAssertEqual(next.contains("\(MetalFXUpscaling.scaleVariable)=\(chosen.text)"), !chosen.isFull)
    }
}
