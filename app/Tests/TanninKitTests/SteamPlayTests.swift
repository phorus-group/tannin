import XCTest
@testable import TanninKit

final class SteamPlayTests: XCTestCase {
    private var root: URL!

    override func setUpWithError() throws {
        root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: ".build/tannin-steamplay-\(UUID().uuidString)")
        for name in ["dxmt", "dxvk", "d9vk"] {
            try FileManager.default.createDirectory(at: root.appending(path: "frameworks/renderer/\(name)/wine"), withIntermediateDirectories: true)
        }
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func engine() throws -> InstalledEngine {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Tests/Fixtures/highball-engines/engine-manifest.json")
        return InstalledEngine(manifest: try EngineManifest.load(from: url), root: root)
    }

    private let entry = try! JSONDecoder().decode(GameDBEntry.self, from: Data("""
        {"id": "testgame", "title": "testgame", "steam_appid": 10, "status": "verified-local", "renderer": "dxvk"}
        """.utf8))

    private var recipe = try! JSONDecoder().decode(Recipe.self, from: Data("""
        {"id": "testgame", "kind": "game", "title": "testgame",
         "steps": [{"type": "environment", "name": "TEST_VAR", "value": "1"}]}
        """.utf8))

    private func settings(applied: Bool) -> BottleSettings {
        var s = BottleSettings(name: "Steam", engineID: "e")
        s.renderer = .dxmt
        s.pins = [Pin(name: "Steam", path: "Program Files (x86)/Steam/steam.exe",
                      environment: ["WINEMSYNC": "0", "WINEESYNC": "0"])]
        if applied {
            s.recipes = ["steam", "testgame"]
            s.gameEnvironment["testgame"] = ["TEST_VAR": "1"]
        }
        return s
    }

    func testPlayAppliesTheGameRecipeFirst() throws {
        let plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: settings(applied: false),
                                  engine: try engine(), withFriends: false, osMajor: 27)
        XCTAssertEqual(plan.recipeToApply, "testgame")
    }

    func testPlayCarriesTheUpscalingVariablesUnlessTheBottleOrGameSetsThem() throws {
        let upscaling = ["DXMT_METALFX_SPATIAL_SWAPCHAIN": "auto", "WINE_COMPATDB": "exe=steam:10;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\10"]
        var s = settings(applied: true)
        var plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: s, engine: try engine(),
                                  withFriends: false, upscaling: upscaling, osMajor: 27)
        XCTAssertEqual(plan.environment["DXMT_METALFX_SPATIAL_SWAPCHAIN"], "auto")
        XCTAssertEqual(plan.environment["WINE_COMPATDB"], "exe=steam:10;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\10")
        s.environment["DXMT_METALFX_SPATIAL_SWAPCHAIN"] = "1"
        plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: s, engine: try engine(),
                              withFriends: false, upscaling: upscaling, osMajor: 27)
        XCTAssertNil(plan.environment["DXMT_METALFX_SPATIAL_SWAPCHAIN"])
        XCTAssertNil(plan.environment["WINE_COMPATDB"], "nothing to measure against the bottle's own choice")
        s.environment = [:]
        s.gameEnvironment["testgame"]?["DXMT_METALFX_SPATIAL_SWAPCHAIN"] = "1"
        plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: s, engine: try engine(),
                              withFriends: false, upscaling: upscaling, osMajor: 27)
        XCTAssertEqual(plan.environment["DXMT_METALFX_SPATIAL_SWAPCHAIN"], "1")
        XCTAssertNil(plan.environment["WINE_COMPATDB"])
    }

    func testPlayNeverAppliesAnOptInRecipe() throws {
        var optIn = recipe
        optIn.optIn = true
        let plan = SteamPlay.plan(appid: 10, entry: entry, recipe: optIn, settings: settings(applied: false),
                                  engine: try engine(), withFriends: false, osMajor: 27)
        XCTAssertNil(plan.recipeToApply)
    }

    func testPlayDoesNotApplyAnAppliedRecipeAgain() throws {
        let plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: settings(applied: true),
                                  engine: try engine(), withFriends: false, osMajor: 27)
        XCTAssertNil(plan.recipeToApply)
    }

    func testPlayStartsSteamWithTheGameStack() throws {
        let plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: settings(applied: true),
                                  engine: try engine(), withFriends: false, osMajor: 27)
        XCTAssertTrue(plan.stopsClient)
        XCTAssertEqual(plan.renderer, .dxvk)
        XCTAssertEqual(plan.environment, ["TEST_VAR": "1"])
        XCTAssertEqual(plan.arguments, ["-silent", "-applaunch", "10"])
    }

    func testPlayKeepsTheBottleModeWhenTheEngineLacksTheRowMode() throws {
        try FileManager.default.removeItem(at: root.appending(path: "frameworks/renderer/dxvk"))
        let plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: settings(applied: true),
                                  engine: try engine(), withFriends: false, osMajor: 27)
        XCTAssertNil(plan.renderer)
    }

    func testPlayKeepsAnExplicitBottleRenderer() throws {
        var settings = settings(applied: true)
        settings.rendererExplicit = true
        let plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: settings,
                                  engine: try engine(), withFriends: false, osMajor: 27)
        XCTAssertNil(plan.renderer)
    }

    private func launchFixture(applied: Bool) throws -> (TanninPaths, InstalledEngine, Bottle) {
        let paths = TanninPaths(home: root)
        let engine = try engine()
        var settings = settings(applied: applied)
        settings.renderer = .wined3d
        let bottle = Bottle(url: paths.bottle("Steam"), settings: settings)
        try FileManager.default.createDirectory(at: bottle.driveC, withIntermediateDirectories: true)
        try bottle.save()
        try FileManager.default.createDirectory(at: engine.wineBinary.deletingLastPathComponent(), withIntermediateDirectories: true)
        try """
        #!/bin/sh
        printf 'arg=<%s>\\n' "$@"
        printf 'recipe=<%s>\\n' "$TEST_VAR"
        printf 'tweak=<%s>\\n' "$TEST_TWEAK"
        printf 'sync=<%s,%s>\\n' "$WINEMSYNC" "$WINEESYNC"
        """.write(to: engine.wineBinary, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: engine.wineBinary.path)
        return (paths, engine, bottle)
    }

    func testTheLogHasAllOutputOfTheProgramWhenTheRunReturns() async throws {
        let (paths, engine, bottle) = try launchFixture(applied: false)
        try """
        #!/bin/sh
        seq 1 200000
        echo testend
        """.write(to: engine.wineBinary, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: engine.wineBinary.path)
        let runner = WineRunner(paths: paths, engine: engine, bottle: bottle)
        for _ in 0..<5 {
            let result = try await runner.run(["testprogram.exe"], label: "testprogram")
            let lines = try String(contentsOf: result.log, encoding: .utf8).split(separator: "\n").map(String.init)
            let end = try XCTUnwrap(lines.firstIndex(of: "testend"), "the last line of the program is missing from the log")
            XCTAssertEqual(lines.firstIndex(of: "200000"), end - 1)
            XCTAssertTrue(lines.last?.hasPrefix("# exit=0") == true, "the footer is the last line: \(lines.suffix(3))")
        }
    }

    func testPlaySendsRowArgumentsToSteamAfterApplyingTheGameRecipe() async throws {
        let (paths, engine, bottle) = try launchFixture(applied: false)
        var entry = entry
        entry.renderer = nil
        entry.launchArgs = ["-test", "two words"]
        entry.launchArgsMinMacOS = "27.0"

        let result = try await SteamPlay.launch(appid: 10, entry: entry, recipe: recipe, paths: paths, engine: engine,
                                                bottle: bottle, withFriends: false)

        XCTAssertEqual(result.exitStatus, 0)
        let output = try String(contentsOf: result.log, encoding: .utf8)
        XCTAssertTrue(output.contains("recipe=<1>"), output)
        XCTAssertEqual(output.split(separator: "\n").filter { $0.hasPrefix("arg=<") }.map(String.init), [
            "arg=<\(bottle.driveC.appending(path: SteamPlay.steamPath).path)>",
            "arg=<-silent>", "arg=<-applaunch>", "arg=<10>", "arg=<-test>", "arg=<two words>",
        ])
        let older = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: bottle.settings, engine: engine,
                                   withFriends: false, osMajor: 26)
        XCTAssertEqual(older.arguments, ["-silent", "-applaunch", "10"])
    }

    func testPlayAppliesANewTweakWithoutRerunningTheGameRecipe() async throws {
        let (paths, engine, bottle) = try launchFixture(applied: true)
        var entry = entry
        entry.renderer = nil
        var game = recipe
        game.steps = [.environment(name: "TEST_VAR", value: "rerun")]
        game.requires = ["testtweak"]
        let tweak = try JSONDecoder().decode(Recipe.self, from: Data("""
            {"id": "testtweak", "kind": "tweak", "title": "testtweak",
             "steps": [{"type": "environment", "name": "TEST_TWEAK", "value": "2"}]}
            """.utf8))

        let result = try await SteamPlay.launch(appid: 10, entry: entry, recipe: game, paths: paths, engine: engine,
                                                bottle: bottle, withFriends: false, resolve: { $0 == tweak.id ? tweak : nil })

        XCTAssertEqual(result.exitStatus, 0)
        let output = try String(contentsOf: result.log, encoding: .utf8)
        XCTAssertTrue(output.contains("recipe=<1>"))
        XCTAssertTrue(output.contains("tweak=<2>"), "The required tweak's setting is missing from Steam's environment")
        XCTAssertEqual(try Bottle.load(bottle.url).settings.recipes, ["steam", "testgame", "testtweak"])
    }

    func testLauncherSyncUsesTheBottleAndCanOverrideItFromTheRecipe() async throws {
        let (paths, engine, fixture) = try launchFixture(applied: false)
        var bottle = fixture
        bottle.settings.sync = .msync
        let recipe = try JSONDecoder().decode(Recipe.self, from: Data("""
        {"id":"teststore","kind":"launcher","title":"Test store","steps":[
          {"type":"pin","pin":{"name":"Store","path":"store.exe","environment":{"WINEMSYNC":"0","WINEESYNC":"0"}}},
          {"type":"pin","pin":{"name":"Store variant","path":"variant.exe","launcherSyncOverrides":{"\(engine.id)":"esync"}}}
        ]}
        """.utf8))
        let store = bottle.driveC.appending(path: "store.exe")
        let variant = bottle.driveC.appending(path: "variant.exe")
        try Data().write(to: store)
        try Data().write(to: variant)
        var installer = RecipeRunner(paths: paths, engine: engine, bottle: bottle)
        _ = try await installer.apply(recipe)
        let installed = try Bottle.load(bottle.url)
        let runner = WineRunner(paths: paths, engine: engine, bottle: installed)

        let pin = try XCTUnwrap(installed.settings.pins.first { $0.name == "Store" })
        let pinned = try await runner.start(pin: pin)
        XCTAssertEqual(pinned.exitStatus, 0)
        let pinnedLog = try String(contentsOf: pinned.log, encoding: .utf8)
        XCTAssertTrue(pinnedLog.contains("sync=<1,0>"), "The launcher pin must use the bottle mode: \(pinnedLog)")

        let direct = try await runner.start(variant)
        XCTAssertEqual(direct.exitStatus, 0)
        let directLog = try String(contentsOf: direct.log, encoding: .utf8)
        XCTAssertTrue(directLog.contains("sync=<0,1>"), "The launcher must use its recipe override: \(directLog)")

        var otherManifest = engine.manifest
        otherManifest.id = "test-other-engine"
        let otherEngine = InstalledEngine(manifest: otherManifest, root: engine.root)
        let other = try await WineRunner(paths: paths, engine: otherEngine, bottle: installed).start(variant)
        XCTAssertEqual(other.exitStatus, 0)
        XCTAssertTrue(try String(contentsOf: other.log, encoding: .utf8).contains("sync=<1,0>"))
    }

    func testSteamWindowUsesBottleSyncOnR9WithAnExistingPin() async throws {
        let (paths, olderEngine, fixture) = try launchFixture(applied: true)
        var bottle = fixture
        let pin = try XCTUnwrap(bottle.settings.pins.first)
        bottle.settings.environment["WINEMSYNC"] = "0"
        let executable = bottle.driveC.appending(path: pin.path)
        try FileManager.default.createDirectory(at: executable.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: executable)

        var manifest = olderEngine.manifest
        manifest.id = "x64-r9"
        let engine = InstalledEngine(manifest: manifest, root: olderEngine.root)
        let runner = WineRunner(paths: paths, engine: engine, bottle: bottle)
        let pinned = try await runner.startResumingKnownSteamCrash(pin: pin)
        XCTAssertEqual(pinned.result.exitStatus, 0)
        let pinnedLog = try String(contentsOf: pinned.result.log, encoding: .utf8)
        XCTAssertTrue(pinnedLog.contains("sync=<1,0>"), "The saved Steam pin must launch with msync: \(pinnedLog)")

        let friends = try await runner.start(executable, arguments: ["steam://open/friends"])
        XCTAssertEqual(friends.exitStatus, 0)
        let friendsLog = try String(contentsOf: friends.log, encoding: .utf8)
        XCTAssertTrue(friendsLog.contains("sync=<1,0>"), "The Friends List must launch with msync: \(friendsLog)")

        manifest.id = "x64-sikarugir10.0_6-r0"
        let legacy = InstalledEngine(manifest: manifest, root: olderEngine.root)
        let older = try await WineRunner(paths: paths, engine: legacy, bottle: bottle).start(pin: pin)
        XCTAssertEqual(older.exitStatus, 0)
        XCTAssertTrue(try String(contentsOf: older.log, encoding: .utf8).contains("sync=<0,0>"))
    }

    func testPlayWithFriendsStartsVisibleSteamWithMsync() async throws {
        let (paths, engine, fixture) = try launchFixture(applied: true)
        var bottle = fixture
        bottle.settings.sync = .esync
        bottle.settings.gameEnvironment["testgame"]?["WINEMSYNC"] = "0"
        bottle.settings.gameEnvironment["testgame"]?["WINEESYNC"] = "1"
        let plan = SteamPlay.plan(appid: 10, entry: entry, recipe: recipe, settings: bottle.settings,
                                  engine: engine, withFriends: true, osMajor: 27)
        XCTAssertFalse(plan.stopsClient)
        XCTAssertEqual(plan.renderer, .dxvk)
        XCTAssertEqual(plan.arguments, ["-applaunch", "10"])

        let result = try await SteamPlay.launch(appid: 10, entry: entry, recipe: recipe, paths: paths, engine: engine,
                                                bottle: bottle, withFriends: true)
        XCTAssertEqual(result.exitStatus, 0)
        let output = try String(contentsOf: result.log, encoding: .utf8)
        XCTAssertTrue(output.contains("recipe=<1>"))
        XCTAssertTrue(output.contains("sync=<1,0>"), "Steam must run with msync: \(output)")
    }
}
