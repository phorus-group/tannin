import XCTest
@testable import TanninKit

final class SteamSeedTests: XCTestCase {
    func testTheSecondBottleGetsTheClientWithoutTheGamesTheAccountsOrTheCaches() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "tannin-seed-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let first = root.appending(path: "first/Steam")
        for file in ["steam.exe", "package/steam_client_win64.manifest", "bin/cef/cef.win64/steamwebhelper.exe",
                     "steamapps/appmanifest_620.acf", "userdata/1/config/localconfig.vdf", "config/loginusers.vdf",
                     "logs/webhelper.txt", "htmlcache/Cookies", "appcache/appinfo.vdf", "depotcache/1.manifest", "dumps/a.dmp"] {
            let url = first.appending(path: file)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(file.utf8).write(to: url)
        }
        let second = root.appending(path: "second/drive_c/Program Files (x86)/Steam")
        try SteamSeed.copyClient(from: first, to: second)
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.appending(path: "steam.exe").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.appending(path: "package/steam_client_win64.manifest").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.appending(path: "bin/cef/cef.win64/steamwebhelper.exe").path))
        for gone in ["steamapps", "userdata", "config", "logs", "htmlcache", "appcache", "depotcache", "dumps"] {
            XCTAssertFalse(FileManager.default.fileExists(atPath: second.appending(path: gone).path), gone)
        }
    }

    func testTheSteamRecipeWithoutItsInstallerKeepsItsOtherSteps() throws {
        let recipe = try Recipe.load(from: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().appending(path: "compat-data/recipes/launchers/steam.json"))
        let seeded = SteamSeed.recipeWithoutInstaller(recipe)
        XCTAssertEqual(seeded.id, "steam")
        XCTAssertEqual(seeded.steps.count, recipe.steps.count - 1)
        XCTAssertFalse(seeded.steps.contains { if case .installer = $0 { return true } else { return false } })
    }
}
