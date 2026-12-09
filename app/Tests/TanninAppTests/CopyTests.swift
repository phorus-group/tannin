import XCTest
@testable import TanninApp

final class CopyTests: XCTestCase {
    func testSteamWaitNoticeUsesTheApprovedText() {
        XCTAssertEqual(copyCatalog["steam.open.wait"], "Stop the game to open Steam.")
    }

    func testAboutCopyrightUsesTheApprovedText() {
        XCTAssertEqual(copyCatalog["about.copyright"], "© 2026 Phorus Group")
    }

    func testMultiplayerCardHasNoFrameRateWarningBeforeLaunch() {
        XCTAssertEqual(copyCatalog["game.online.body"], "")
    }
}
