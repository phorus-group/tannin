import XCTest
@testable import TanninKit

final class EngineWinetricksTests: XCTestCase {
    func testWinetricksIsFoundInTheEngineArchive() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "tannin-winetricks-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Tests/Fixtures/highball-engines/engine-manifest.json")
        let engine = InstalledEngine(manifest: try EngineManifest.load(from: url), root: root)
        XCTAssertNil(engine.winetricks)
        let script = root.appending(path: "engine/tools/winetricks")
        try FileManager.default.createDirectory(at: script.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("#!/bin/sh\n".utf8).write(to: script)
        XCTAssertEqual(engine.winetricks?.path, script.path)
    }
}
