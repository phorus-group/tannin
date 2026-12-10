import XCTest
@testable import TanninKit
@testable import TanninApp

final class FreeSpaceTests: XCTestCase {
    @MainActor
    func testSetupMeasuresTheVolumeOfTheTanninFolder() throws {
        let root = URL(fileURLWithPath: "/Volumes/testdisk/Tannin")
        let model = AppModel(paths: TanninPaths(home: root), startServices: false)
        XCTAssertEqual(model.freeSpaceFolder.path, "/Volumes")
        let home = try TestSteamHome()
        defer { home.tearDown() }
        XCTAssertEqual(home.model().freeSpaceFolder.path, home.paths.home.path)
    }
}
