import XCTest
@testable import TanninKit

final class TanninErrorTextTests: XCTestCase {
    func testLocalizedDescriptionIsTheWrittenText() {
        let error: Error = TanninError.failed("testname failed.")
        XCTAssertEqual(error.localizedDescription, TanninError.failed("testname failed.").description)
    }
}
