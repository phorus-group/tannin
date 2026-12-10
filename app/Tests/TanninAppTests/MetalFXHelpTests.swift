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
            let icon = elements.first { $0.label == T(key) && $0.role == "AXButton" }
            XCTAssertNotNil(icon, "\(name) has no \(key) icon: \(elements.map { "\($0.role) \($0.label)" })")
            XCTAssertEqual(icon?.press(), true, "\(name): the \(key) icon has no press action")
            try await rendered.settle()
            let shown = rendered.popoverTexts()
            XCTAssertTrue(shown.contains(T(key)), "\(name): pressing the \(key) icon shows \(shown)")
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

    @MainActor
    func testTheCalibrationResultOnTheGamePageHasAnInfoIconWithItsHelp() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the views needs the accessibility permission")
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let game = try XCTUnwrap(model.game(620))
        let id = PlayLink.Target.steam(appid: 620).libraryID
        UserDefaults.standard.set([id: "input 1728x1117\noutput 3456x2234\non 132.4\noff 190.2\n"], forKey: MetalFXUpscaling.gameMeasurementsKey)
        defer { UserDefaults.standard.removeObject(forKey: MetalFXUpscaling.gameMeasurementsKey) }
        let rendered = RenderedView(UpscalingSwitch(game: game).environment(model), width: 900, height: 700)
        defer { rendered.close() }
        try await rendered.settle()
        let elements = await rendered.elements()
        let text = T("game.metalFX.result.info")
        XCTAssertEqual(text, "Calibration doesn\u{2019}t test full resolution. If a game runs just as well at full resolution, turn MetalFX off for a sharper picture.")
        let icon = elements.first { $0.label == text && $0.role == "AXButton" }
        XCTAssertNotNil(icon, "no result info icon: \(elements.map { "\($0.role) \($0.label)" })")
        XCTAssertEqual(icon?.press(), true)
        try await rendered.settle()
        XCTAssertTrue(rendered.popoverTexts().contains(text), "\(rendered.popoverTexts())")
    }
}
