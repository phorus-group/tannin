import XCTest
@testable import TanninKit

final class SteamDownloadProgressTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "steam-progress-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder.appending(path: "package"), withIntermediateDirectories: true)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: folder) }

    func testManifestOfADownloadGivesTheBytesDoneAndTheTotal() throws {
        let file = folder.appending(path: "appmanifest_1086940.acf")
        try #""AppState" { "appid" "1086940" "name" "Baldur's Gate 3" "StateFlags" "1026" "BytesToDownload" "1000" "BytesDownloaded" "250" }"#
            .write(to: file, atomically: true, encoding: .utf8)
        let game = try XCTUnwrap(SteamLibrary.parseManifest(file))
        XCTAssertEqual(game.bytesDownloaded, 250)
        XCTAssertEqual(game.bytesToDownload, 1000)
        XCTAssertEqual(game.downloadFraction, 0.25)
    }

    func testClientVersionComesFromThePackageManifest() throws {
        try "\"steam_client_win32\"\n{\n\t\"version\"\t\t\"1769731672\"\n}\n"
            .write(to: folder.appending(path: "package/steam_client_win32.manifest"), atomically: true, encoding: .utf8)
        XCTAssertEqual(SteamLibrary.clientVersion(steamRoot: folder), "1769731672")
    }
}
