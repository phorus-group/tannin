import XCTest
@testable import TanninKit
@testable import TanninApp

final class BottleGraphicsLineTests: XCTestCase {
    @MainActor
    func testTheGraphicsRowNamesALayerSetByHand() {
        var settings = BottleSettings(name: "testbottle", engineID: "testengine")
        settings.renderer = .dxvk
        XCTAssertEqual(AppModel.graphicsLine(settings), T("bottle.graphics.auto"))
        settings.rendererExplicit = true
        XCTAssertEqual(AppModel.graphicsLine(settings), Renderer.displayName(.dxvk))
    }
}
