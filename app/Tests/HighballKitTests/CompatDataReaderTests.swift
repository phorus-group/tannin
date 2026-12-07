import XCTest
@testable import HighballKit

final class CompatDataReaderTests: XCTestCase {
    private func folder(_ files: [String: String]) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appending(path: "tn-compat-\(UUID().uuidString)", directoryHint: .isDirectory)
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (name, text) in files {
            try Data(text.utf8).write(to: dir.appending(path: name))
        }
        return dir
    }

    func testTheGameIndexSkipsAFileThatCompatCheckRefuses() throws {
        let dir = try folder([
            "good.json": #"{"id": "good", "title": "Good Game", "status": "community", "steam_appid": 10, "provenance": "testname"}"#,
            "bad-status.json": #"{"id": "bad-status", "title": "Bad Status", "status": "great", "steam_appid": 20, "provenance": "testname"}"#,
            "no-source.json": #"{"id": "no-source", "title": "No Source", "status": "community", "steam_appid": 30}"#,
        ])
        let db = GameDB(directories: [dir])
        XCTAssertNotNil(db[10])
        XCTAssertNil(db[20])
        XCTAssertNil(db[30])
    }

    func testARecipeThatCompatCheckRefusesDoesNotLoad() throws {
        let dir = try folder([
            "good.json": #"{"id": "good", "kind": "tweak", "title": "Good", "provenance": "testname", "steps": [{"type": "note", "text": "testname"}]}"#,
            "bad.json": #"{"id": "bad", "kind": "tweak", "title": "Bad", "steps": [{"type": "note", "text": "testname"}]}"#,
        ])
        XCTAssertNoThrow(try Recipe.load(from: dir.appending(path: "good.json")))
        XCTAssertThrowsError(try Recipe.load(from: dir.appending(path: "bad.json")))
    }
}
