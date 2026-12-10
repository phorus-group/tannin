import XCTest
@testable import TanninApp

final class UpdateCheckTests: XCTestCase {
    func testTheLastCheckIsTheLastFeedCheckThatEndedWithoutAnError() throws {
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-update-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = Date(timeIntervalSince1970: 1000), second = Date(timeIntervalSince1970: 2000), third = Date(timeIntervalSince1970: 3000)
        UpdateCheck.record(error: nil, at: first, defaults: defaults)
        XCTAssertEqual(UpdateCheck.last(defaults), first)
        UpdateCheck.record(error: NSError(domain: "SUSparkleErrorDomain", code: 1001), at: second, defaults: defaults)
        XCTAssertEqual(UpdateCheck.last(defaults), second, "no update found is a completed check")
        UpdateCheck.record(error: NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet), at: third, defaults: defaults)
        XCTAssertEqual(UpdateCheck.last(defaults), second)
    }
}
