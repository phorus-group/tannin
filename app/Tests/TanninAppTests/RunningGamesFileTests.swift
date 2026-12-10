import XCTest
@testable import TanninKit
@testable import TanninApp

final class RunningGamesFileTests: XCTestCase {
    @MainActor
    func testTheAppWritesTheGamesItSeesRunningForTheCommandLine() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let game = try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        XCTAssertNotNil(model.runningGames[620])
        XCTAssertEqual(RunningGames.read(paths: home.paths)?.games, ["steam:620"])
        home.stop(game)
        await model.refreshProcesses()
        XCTAssertEqual(RunningGames.read(paths: home.paths)?.games, [])
    }
}
