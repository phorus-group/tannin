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

    func testAboutWindowShowsTheLicenceAndWhatTanninIsBuiltOn() {
        let credits = aboutCredits().string
        for key in ["about.licence", "about.highball", "about.credits", "about.names"] {
            XCTAssertTrue(credits.contains(T(key)), key)
        }
    }
}
