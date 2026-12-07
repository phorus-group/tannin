import CompatData
import XCTest

final class CheckerTests: XCTestCase {
    private let fixtures = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "fixtures", directoryHint: .isDirectory)

    func testTheGoodFolderHasNoProblem() throws {
        let result = try Checker(root: fixtures.appending(path: "good")).check()
        XCTAssertGreaterThan(result.files, 0)
        XCTAssertEqual(result.problems.map(\.description), [])
    }

    func testEachBadFolderGivesItsProblem() throws {
        let bad = fixtures.appending(path: "bad", directoryHint: .isDirectory)
        let cases = try FileManager.default.contentsOfDirectory(at: bad, includingPropertiesForKeys: nil)
            .filter { $0.hasDirectoryPath }
        XCTAssertEqual(cases.count, 12)
        for folder in cases {
            let expected = try String(contentsOf: folder.appending(path: "expected.txt"), encoding: .utf8)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let problems = try Checker(root: folder).check().problems.map(\.description)
            XCTAssertTrue(problems.contains { $0.contains(expected) }, "\(folder.lastPathComponent): \(problems)")
        }
    }
}
