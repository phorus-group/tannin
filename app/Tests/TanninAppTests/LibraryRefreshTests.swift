import XCTest
@testable import TanninKit
@testable import TanninApp

final class LibraryRefreshTests: XCTestCase {
    @MainActor
    func testTheLibraryFollowsSteamsInstallsWhileTanninRuns() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        model.reloadLibrary()
        XCTAssertNil(model.game(620))
        try home.install(appid: 620, downloading: true)
        await model.tick()
        XCTAssertEqual(model.game(620)?.installed?.isFullyInstalled, false)
        try await Task.sleep(for: .milliseconds(1100))
        try home.install(appid: 620)
        await model.tick()
        XCTAssertEqual(model.game(620)?.installed?.isFullyInstalled, true)
    }

    @MainActor
    func testAFirstReadOfABottleThatWentAwayIsNotShown() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        let read = model.loadLibraryFirstTime()
        model.bottles = []
        await read?.value
        XCTAssertNil(model.game(620))
        XCTAssertTrue(model.libraryLoaded)
    }
}
