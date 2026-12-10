import XCTest
@testable import TanninKit

final class RepositoryURLTests: XCTestCase {
    func testReportsGoToThePhorusGroupRepository() throws {
        XCTAssertEqual(reportRepo, "phorus-group/tannin")
        let home = FileManager.default.temporaryDirectory.appending(path: "tannin-repo-url-\(UUID().uuidString)")
        let paths = TanninPaths(home: home)
        try paths.ensure()
        defer { try? FileManager.default.removeItem(at: home) }
        let bug = try XCTUnwrap(URLComponents(url: BugReport.url(version: "0.9.6", paths: paths, samplingLiveGames: false),
                                              resolvingAgainstBaseURL: false))
        XCTAssertEqual(bug.host, "github.com")
        XCTAssertEqual(bug.path, "/phorus-group/tannin/issues/new")
    }

    func testTheUpdateFeedIsThePhorusGroupRelease() throws {
        let script = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Scripts/make-app.sh")
        let text = try String(contentsOf: script, encoding: .utf8)
        XCTAssertTrue(text.contains(#"FEED_URL="https://github.com/phorus-group/tannin/releases/latest/download/appcast.xml""#))
    }
}
