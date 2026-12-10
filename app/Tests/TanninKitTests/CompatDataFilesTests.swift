import XCTest
@testable import TanninKit

final class CompatDataFilesTests: XCTestCase {
    func testTheCommandLineFindsRecipesAndGameFilesOutsideTheRepository() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "compat-files-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = TanninPaths(home: root.appending(path: "home"))
        let resources = root.appending(path: "Tannin.app/Contents/Resources")
        try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
        try "{}".write(to: resources.appending(path: "steam.json"), atomically: true, encoding: .utf8)
        XCTAssertEqual(CompatDataFiles.recipe("steam", paths: paths, appResources: resources)?.lastPathComponent, "steam.json")
        let downloaded = GameListUpdate.directory(paths: paths).appending(path: "recipes/games")
        try FileManager.default.createDirectory(at: downloaded, withIntermediateDirectories: true)
        try "{}".write(to: downloaded.appending(path: "testgame.json"), atomically: true, encoding: .utf8)
        XCTAssertEqual(CompatDataFiles.recipe("testgame", paths: paths, appResources: resources)?.path, downloaded.appending(path: "testgame.json").path)
        XCTAssertTrue(GameDB.defaultDirectories(paths: paths, appResources: resources).contains(resources.appending(path: "db-games")))
        XCTAssertEqual(CompatDataFiles.appResources(of: root.appending(path: "Tannin.app/Contents/Helpers/tannin"))?.path, resources.path)
    }
}
