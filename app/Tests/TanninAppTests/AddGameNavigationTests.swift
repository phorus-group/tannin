import XCTest
@testable import TanninKit
@testable import TanninApp

final class AddGameNavigationTests: XCTestCase {
    @MainActor
    func testRowOfAGameNotInTheLibraryOpensItsStorePageAndClosesTheSheet() {
        let model = AppModel(paths: TanninPaths(home: FileManager.default.temporaryDirectory.appending(path: "addgame-\(UUID().uuidString)")), startServices: false)
        model.addGameOpen = true
        model.openFromAddGame(730)
        XCTAssertFalse(model.addGameOpen)
        XCTAssertEqual(model.page, .storeGame(730))
    }

    @MainActor
    func testRunWindowsProgramOpensAddGameOnFromAFile() {
        let model = AppModel(paths: TanninPaths(home: FileManager.default.temporaryDirectory.appending(path: "addgame-\(UUID().uuidString)")), startServices: false)
        model.runWindowsProgram()
        XCTAssertTrue(model.addGameOpen)
        XCTAssertEqual(model.addGameTab, 1)
    }
}
