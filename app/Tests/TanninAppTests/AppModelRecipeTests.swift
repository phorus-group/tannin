import XCTest
import TanninKit
@testable import TanninApp

final class AppModelRecipeTests: XCTestCase {
    func testPlayLooksUpTheUpdatedGameRecipeByRowID() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: ".build/tannin-app-recipes-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = TanninPaths(home: root)
        let entry = try JSONDecoder().decode(GameDBEntry.self, from: Data("""
            {"id": "portal-2", "title": "testgame", "steam_appid": 10, "status": "verified-local"}
            """.utf8))
        let original = try XCTUnwrap(AppModel.gameRecipe(for: entry, paths: paths))
        XCTAssertEqual(original.id, entry.id)
        XCTAssertNotEqual(original.title, "testrecipe")

        let recipes = GameListUpdate.directory(paths: paths).appending(path: "recipes/games")
        try FileManager.default.createDirectory(at: recipes, withIntermediateDirectories: true)
        let file = recipes.appending(path: "portal-2.json")
        try """
        {"id": "portal-2", "kind": "game", "title": "testrecipe", "provenance": "testsource",
         "steps": [{"type": "note", "text": "testnote"}]}
        """.write(to: file, atomically: true, encoding: .utf8)

        XCTAssertEqual(AppModel.gameRecipe(for: entry, paths: paths)?.title, "testrecipe")
    }

    func testLauncherRecipesAreReadOnlyFromTheApp() throws {
        let paths = TanninPaths(home: try home())
        defer { try? FileManager.default.removeItem(at: paths.home) }
        let recipes = GameListUpdate.directory(paths: paths).appending(path: "recipes/launchers")
        try FileManager.default.createDirectory(at: recipes, withIntermediateDirectories: true)
        try """
        {"id": "steam", "kind": "launcher", "title": "testrecipe", "provenance": "testsource",
         "steps": [{"type": "note", "text": "testnote"}]}
        """.write(to: recipes.appending(path: "steam.json"), atomically: true, encoding: .utf8)

        XCTAssertEqual(try AppModel.recipe("steam", paths: paths).title, "Steam")
    }

    func testADownloadedRecipeThatDoesNotDecodeFallsBackToTheAppCopy() throws {
        let paths = TanninPaths(home: try home())
        defer { try? FileManager.default.removeItem(at: paths.home) }
        let entry = try JSONDecoder().decode(GameDBEntry.self, from: Data("""
            {"id": "portal-2", "title": "testgame", "steam_appid": 10, "status": "verified-local"}
            """.utf8))
        let recipes = GameListUpdate.directory(paths: paths).appending(path: "recipes/games")
        try FileManager.default.createDirectory(at: recipes, withIntermediateDirectories: true)
        try """
        {"id": "portal-2", "kind": "game", "title": "testrecipe", "provenance": "testsource",
         "steps": [{"type": "testnewstep"}]}
        """.write(to: recipes.appending(path: "portal-2.json"), atomically: true, encoding: .utf8)

        XCTAssertEqual(AppModel.gameRecipe(for: entry, paths: paths)?.title, "Portal 2")
    }

    private func home() throws -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: ".build/tannin-app-recipes-\(UUID().uuidString)")
    }
}
