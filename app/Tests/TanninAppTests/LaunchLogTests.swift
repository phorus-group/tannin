import XCTest
@testable import TanninKit
@testable import TanninApp

final class LaunchLogTests: XCTestCase {
    @MainActor
    private func playing(_ home: TestSteamHome, recipe: Bool = false) async throws -> AppModel {
        try home.installWineStandIn(in: home.engine)
        try FileManager.default.createDirectory(at: home.engine.renderersDir.appending(path: "dxmt/wine"), withIntermediateDirectories: true)
        try home.install(appid: 620)
        let model = home.model()
        if recipe {
            let games = home.root.appending(path: "games")
            try FileManager.default.createDirectory(at: games, withIntermediateDirectories: true)
            try """
            {"id": "testgame", "title": "testgame", "steam_appid": 620, "status": "community", "renderer": null, "anticheat": null,
             "provenance": "testgame", "notes": "testgame", "knownIssues": [], "launchArgs": null, "lastVerified": null}
            """.write(to: games.appending(path: "testgame.json"), atomically: true, encoding: .utf8)
            model.gameDB = GameDB(directories: [games])
            let recipes = GameListUpdate.directory(paths: home.paths).appending(path: "recipes/games")
            try FileManager.default.createDirectory(at: recipes, withIntermediateDirectories: true)
            try """
            {"id": "testgame", "kind": "game", "title": "testgame", "provenance": "testgame", "requires": [],
             "steps": [{"type": "renderer", "renderer": "dxmt"}]}
            """.write(to: recipes.appending(path: "testgame.json"), atomically: true, encoding: .utf8)
        }
        model.reloadLibrary()
        model.play(try XCTUnwrap(model.game(620)), withFriends: false)
        _ = try await home.runningSteamEnvironment()
        return model
    }

    @MainActor
    func testShowLogOpensTheLogOfThisStartWhileANewerLogIsWritten() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = try await playing(home)
        try "testline other".write(to: home.paths.logs.appending(path: "99999999T999999Z-Steam-steamwebhelper.exe.log"), atomically: true,
                                   encoding: .utf8)
        model.openGameLog(620, title: "testgame")
        XCTAssertTrue(model.logText.contains("-applaunch 620"), "Show Log opens this start's log: \(model.logText)")
        XCTAssertFalse(model.logText.contains("testline other"))
    }

    @MainActor
    func testTheReportFactsComeFromThisStartAfterItsRecipeAndNotForTheNextRun() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = try await playing(home, recipe: true)
        let header = try XCTUnwrap(model.gameLogs[620].flatMap { AppModel.launchFacts(fromLog: $0) }, "the log of this start is known")
        XCTAssertEqual(header.renderer, "dxmt", "the recipe changed the renderer before the launch")
        var game = try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        home.stop(game)
        await model.refreshProcesses()
        XCTAssertEqual(SessionWatch.last(appid: 620, in: home.paths.logs)?.renderer, "dxmt", "the session has the renderer the game started with")

        var bottle = try Bottle.load(home.bottle.url)
        bottle.settings.renderer = .wined3d
        try bottle.save()
        model.reloadBottles()
        _ = ProcessTable.terminate(ProcessTable.processes(ofPrefix: home.bottle.url))
        try await Task.sleep(for: .milliseconds(500))
        game = try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        home.stop(game)
        await model.refreshProcesses()
        XCTAssertEqual(SessionWatch.last(appid: 620, in: home.paths.logs)?.renderer, "wined3d",
                       "a later run from Steam's window takes the bottle's renderer")
    }
}
