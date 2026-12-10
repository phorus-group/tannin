import XCTest
@testable import TanninKit
@testable import TanninApp

final class ProblemReportTests: XCTestCase {
    @MainActor
    func testReportAProblemOpensTheBugFormWithTheVersionAndTheNewestLog() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try FileManager.default.createDirectory(at: home.paths.logs, withIntermediateDirectories: true)
        try "# tannin testengine bottle=Steam\\nerr:testline\\n".write(to: home.paths.logs.appending(path: "20261210-Steam.log"),
                                                                   atomically: true, encoding: .utf8)
        let model = home.model()
        var opened: [URL] = []
        model.openInBrowser = { opened.append($0) }
        await model.reportProblem(samplingLiveGames: false).value
        let url = try XCTUnwrap(opened.first)
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first { $0.name == "template" }?.value, "bug.yml")
        XCTAssertNotNil(items.first { $0.name == "version" }?.value)
        XCTAssertTrue(items.first { $0.name == "log" }?.value?.contains("testline") == true)
    }
}
