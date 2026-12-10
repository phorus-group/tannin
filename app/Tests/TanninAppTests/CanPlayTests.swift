import XCTest
@testable import TanninKit
@testable import TanninApp

final class CanPlayTests: XCTestCase {
    @MainActor
    func testPlayIsOfferedOnlyForAnInstalledSupportedGameThatIsNotStartingOrRunning() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 10)
        try home.install(appid: 20, installdir: "downloading", downloading: true)
        let model = home.model()
        model.reloadLibrary()
        let installed = try XCTUnwrap(model.game(10))
        XCTAssertTrue(model.canPlay(installed))
        XCTAssertFalse(model.canPlay(try XCTUnwrap(model.game(20))))
        let notInstalled = LibraryGame(appid: 30, name: "testgame", compat: .works, antiCheat: nil, kernelAntiCheat: false,
                                       installed: nil, art: nil, renderer: nil)
        XCTAssertFalse(model.canPlay(notInstalled))
        let kernel = LibraryGame(appid: 10, name: "testgame", compat: .notSupported, antiCheat: "testcheat", kernelAntiCheat: true,
                                 installed: installed.installed, art: nil, renderer: nil)
        XCTAssertFalse(model.canPlay(kernel))
        model.startingGame = 10
        XCTAssertFalse(model.canPlay(installed))
        model.startingGame = nil
        model.runningGames[10] = Date()
        XCTAssertFalse(model.canPlay(installed))
    }
}
