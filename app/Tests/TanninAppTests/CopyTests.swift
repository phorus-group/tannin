import XCTest
@testable import TanninApp

final class CopyTests: XCTestCase {
    func testAboutCopyrightUsesTheApprovedText() {
        XCTAssertEqual(copyCatalog["about.copyright"], "© 2026 Phorus Group")
    }
}
