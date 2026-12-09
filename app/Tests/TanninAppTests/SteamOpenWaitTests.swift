import XCTest
@testable import TanninKit
@testable import TanninApp

final class SteamOpenWaitTests: XCTestCase {
    @MainActor
    func testOpeningSteamAndPlayingWithFriendsShowNoticeWhileGameBlocksSync() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: ".build/tannin-steam-notice-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = TanninPaths(home: root)
        let engine = InstalledEngine(
            manifest: EngineManifest(id: "testengine", displayName: "Test", arch: "x86_64", minMacOS: "14.0", components: [:]),
            root: root.appending(path: "engine")
        )
        var settings = BottleSettings(name: "Steam", engineID: engine.id)
        settings.renderer = .wined3d
        settings.recipes = ["steam"]
        settings.pins = [Pin(name: "Steam", path: SteamPlay.steamPath)]
        let bottle = Bottle(url: paths.bottle("Steam"), settings: settings)
        let steam = bottle.driveC.appending(path: SteamPlay.steamPath)
        let gameFolder = steam.deletingLastPathComponent().appending(path: "steamapps/common/testgame")
        try FileManager.default.createDirectory(at: gameFolder, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/bin/sleep"), to: steam)
        try Shell.run("/usr/bin/codesign", ["--force", "--sign", "-", steam.path])
        try bottle.save()

        let client = Process()
        client.executableURL = steam
        client.arguments = ["30"]
        client.environment = ["WINEPREFIX": bottle.url.path, "WINEMSYNC": "0", "WINEESYNC": "0"]
        client.currentDirectoryURL = bottle.driveC
        try client.run()
        defer { if client.isRunning { client.terminate() }; client.waitUntilExit() }

        let gameProcess = Process()
        gameProcess.executableURL = URL(fileURLWithPath: "/bin/sleep")
        gameProcess.arguments = ["30"]
        gameProcess.currentDirectoryURL = gameFolder
        try gameProcess.run()
        defer { if gameProcess.isRunning { gameProcess.terminate() }; gameProcess.waitUntilExit() }
        try await Task.sleep(for: .milliseconds(200))

        let runner = WineRunner(paths: paths, engine: engine, bottle: bottle)
        let live = try XCTUnwrap(runner.runningSteamEnvironment())
        XCTAssertEqual(live["WINEMSYNC"], "0")
        XCTAssertTrue(runner.steamGameIsRunning())
        XCTAssertEqual(runner.launcherSync(for: steam), .msync)

        let model = AppModel(paths: paths, startServices: false)
        model.engine = engine
        model.bottles = [bottle]
        await model.refreshProcesses()
        XCTAssertTrue(model.steamRunning)
        model.page = .steam
        let open = try XCTUnwrap(model.openSteam())
        await open.value
        XCTAssertEqual(model.steamOpenWaitPage, .steam)

        let game = LibraryGame(appid: 10, name: "testgame", compat: .works, antiCheat: nil,
                               kernelAntiCheat: false, installed: nil, art: nil, renderer: nil)
        model.page = .game(game.appid)
        let play = try XCTUnwrap(model.play(game, withFriends: true))
        await play.value
        XCTAssertEqual(model.steamOpenWaitPage, .game(game.appid))
        XCTAssertNil(model.startingGame)
        XCTAssertTrue(client.isRunning)
        XCTAssertTrue(gameProcess.isRunning)
    }
}
