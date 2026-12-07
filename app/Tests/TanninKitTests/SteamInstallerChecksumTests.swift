import XCTest
@testable import TanninKit

final class SteamInstallerChecksumTests: XCTestCase {
    private var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "tannin-steam-sha-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    func testTheSteamRecipeRefusesAnInstallerThatDoesNotMatchItsChecksum() async throws {
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        var steam = try Recipe.load(from: repo.appending(path: "compat-data/recipes/launchers/steam.json"))
        let other = root.appending(path: "SteamSetup.exe")
        try Data("testname".utf8).write(to: other)
        var pinned: String?
        steam.steps = steam.steps.map { step in
            guard case let .installer(_, sha256, arguments, label, slow, okExitCodes) = step else { return step }
            pinned = sha256
            return .installer(url: other, sha256: sha256, arguments: arguments, label: label, slow: slow, okExitCodes: okExitCodes)
        }
        XCTAssertEqual(pinned?.count, 64)

        let manifest = try EngineManifest.load(from: repo.appending(path: "app/Tests/Fixtures/highball-engines/engine-manifest.json"))
        let bottleDir = root.appending(path: "bottle")
        try FileManager.default.createDirectory(at: bottleDir, withIntermediateDirectories: true)
        var runner = RecipeRunner(paths: TanninPaths(home: root.appending(path: "home")),
                                  engine: InstalledEngine(manifest: manifest, root: root.appending(path: "engine")),
                                  bottle: Bottle(url: bottleDir, settings: BottleSettings(name: "Steam", engineID: manifest.id)))
        do {
            _ = try await runner.apply(steam)
            XCTFail("the installer ran")
        } catch let TanninError.checksumMismatch(file, expected, _) {
            XCTAssertEqual(file, "SteamSetup.exe")
            XCTAssertEqual(expected, pinned)
        }
    }
}
