import SwiftUI
import XCTest
@testable import TanninApp

final class MetalFXHelpTests: XCTestCase {
    func testBothMetalFXSwitchesExplainMetalFXAndWarnAboutGlitches() {
        XCTAssertEqual(MetalFXHelpIcons.texts, [T("metalFX.info"), T("metalFX.warning")])
        for (name, body) in [("game page", String(reflecting: UpscalingSwitch.Body.self)), ("Settings", String(reflecting: SettingsView.Body.self))] {
            XCTAssertTrue(body.contains("MetalFXHelpIcons"), "\(name) has no MetalFX help icons")
        }
    }
}
