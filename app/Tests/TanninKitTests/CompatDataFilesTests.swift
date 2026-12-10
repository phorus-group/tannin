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

final class GameDBPrecedenceTests: XCTestCase {
    func testTheFirstFolderWinsForEveryKeyOfAGame() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "gamedb-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let downloaded = root.appending(path: "downloaded"), bundled = root.appending(path: "bundled")
        for (dir, status) in [(downloaded, "verified-local"), (bundled, "community")] {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let json = #"{"id":"testgame","title":"Testgame","steam_appid":620,"epic_app_name":"Test","status":"\#(status)","provenance":"testdata"}"#
            try json.write(to: dir.appending(path: "testgame.json"), atomically: true, encoding: .utf8)
        }
        let db = GameDB(directories: [downloaded, bundled])
        XCTAssertEqual(db[620]?.status, "verified-local")
        XCTAssertEqual(db.byEpicAppName["Test"]?.status, "verified-local")
        XCTAssertEqual(db.byTitle["testgame"]?.status, "verified-local")
    }
}
