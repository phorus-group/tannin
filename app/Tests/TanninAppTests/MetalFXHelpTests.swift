import SwiftUI
import XCTest
@testable import TanninKit
@testable import TanninApp

final class MetalFXHelpTests: XCTestCase {
    @MainActor
    private func assertHelpIcons<V: View>(_ view: V, _ name: String) async throws {
        let rendered = RenderedView(view, width: 900, height: 700)
        defer { rendered.close() }
        try await rendered.settle()
        let elements = await rendered.elements()
        for key in ["metalFX.info", "metalFX.warning"] {
            XCTAssertTrue(elements.contains { $0.label == T(key) && $0.help == T(key) },
                          "\(name) has no \(key) icon with its help text: \(elements.map { "\($0.role) \($0.label) \($0.help)" })")
        }
    }

    @MainActor
    func testBothMetalFXSwitchesShowTheInfoAndWarningIconsWithTheirHelp() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the views needs the accessibility permission")
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let game = try XCTUnwrap(model.game(620))
        try await assertHelpIcons(UpscalingSwitch(game: game).environment(model), "the game page")
        model.settingsTab = .general
        try await assertHelpIcons(SettingsView().environment(model), "Settings")
    }
}
