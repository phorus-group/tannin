import XCTest
@testable import TanninKit

final class SteamCoverArtTests: XCTestCase {
    private let jpeg = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x00])
    private var home: URL!

    override func setUp() {
        home = FileManager.default.temporaryDirectory.appending(path: "covers-\(UUID().uuidString)")
    }

    override func tearDown() { try? FileManager.default.removeItem(at: home) }

    private func art(_ replies: [String: (Data, Int)], asked: Asked = Asked()) -> SteamCoverArt {
        SteamCoverArt(paths: TanninPaths(home: home)) { url in
            asked.add(url)
            return replies.first { url.absoluteString.contains($0.key) }?.value ?? (Data(), 404)
        }
    }

    final class Asked: @unchecked Sendable {
        private let lock = NSLock()
        private var urls: [URL] = []
        func add(_ url: URL) { lock.lock(); urls.append(url); lock.unlock() }
        var all: [URL] { lock.lock(); defer { lock.unlock() }; return urls }
    }

    func testFixedLibraryArtIsDownloadedIntoTheDataFolder() async throws {
        let file = try await XCTUnwrapAsync(await art(["730/library_600x900.jpg": (jpeg, 200)]).file(appid: 730))
        XCTAssertEqual(file.path, home.appending(path: "covers/730.jpg").path)
        XCTAssertEqual(try Data(contentsOf: file), jpeg)
    }

    func testCachedArtIsUsedWithoutTheNetwork() async throws {
        let asked = Asked()
        _ = await art(["730/library_600x900.jpg": (jpeg, 200)], asked: asked).file(appid: 730)
        let again = await art([:], asked: asked).file(appid: 730)
        XCTAssertNotNil(again)
        XCTAssertEqual(asked.all.count, 1)
    }

    func testHashedArtOfTheStoreIsUsedWhenTheFixedNameIsMissing() async throws {
        let items = #"{"response":{"store_items":[{"assets":{"asset_url_format":"steam/apps/2062430/${FILENAME}?t=1","library_capsule":"b6ca/library_600x900.jpg","header":"a157/header.jpg"}}]}}"#
        let file = await art(["GetItems": (Data(items.utf8), 200), "2062430/b6ca/library_600x900.jpg": (jpeg, 200)]).file(appid: 2062430)
        XCTAssertNotNil(file)
    }

    func testNoArtAndPagesThatAreNotImagesLeaveNoFile() async {
        let html = Data("<html>".utf8)
        let file = await art(["library_600x900.jpg": (html, 200), "GetItems": (Data(#"{"response":{}}"#.utf8), 200)]).file(appid: 5)
        XCTAssertNil(file)
        XCTAssertFalse(FileManager.default.fileExists(atPath: home.appending(path: "covers/5.jpg").path))
    }

    private func XCTUnwrapAsync<T>(_ value: T?) async throws -> T { try XCTUnwrap(value) }
}
