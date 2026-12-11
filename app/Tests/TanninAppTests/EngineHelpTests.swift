import SwiftUI
import XCTest
@testable import TanninKit
@testable import TanninApp

final class EngineHelpTests: XCTestCase {
    @MainActor
    private func assertHelp<V: View>(_ view: V, _ keys: [String], absent: [String] = [], _ name: String) async throws {
        let rendered = RenderedView(view, width: 900, height: 900)
        defer { rendered.close() }
        try await rendered.settle()
        try await Task.sleep(for: .seconds(1))
        try await rendered.settle()
        let elements = await rendered.elements()
        for text in keys.map({ T($0) }) {
            let icon = elements.first { $0.label == text && $0.role == "AXButton" }
            XCTAssertNotNil(icon, "\(name) has no icon for \(text): \(elements.map { "\($0.role) \($0.label)" })")
            XCTAssertEqual(icon?.press(), true)
            try await rendered.settle()
            XCTAssertTrue(rendered.popoverTexts().contains(text), "\(name): pressing the icon shows \(rendered.popoverTexts())")
            _ = icon?.press()
            try await rendered.settle()
        }
        for text in absent.map({ T($0) }) {
            XCTAssertNil(elements.first { $0.label == text }, "\(name) shows \(text)")
        }
    }

    @MainActor
    func testSettingsExplainsEachEngineAndWarnsAboutTheAppleSiliconOne() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the views needs the accessibility permission")
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        model.appleSiliconMac = true
        model.settingsTab = .engine
        try await assertHelp(SettingsView().environment(model),
                             ["engine.info.automatic", "engine.info.appleSilicon", "engine.info.intel", "engine.warning.appleSilicon"], "Settings")
    }

    @MainActor
    func testTheGamePageExplainsTheVulkanDriversOnlyForAVulkanGameOnTheAppleSiliconEngine() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the views needs the accessibility permission")
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.appleSiliconMac = true
        model.bundledARM64ManifestURL = nil
        model.reloadLibrary()
        let game = try XCTUnwrap(model.game(620))
        let vulkan = ["vulkan.info", "vulkan.info.automatic", "vulkan.info.kosmicKrisp", "vulkan.info.moltenVK", "vulkan.warning.kosmicKrisp"]
        try await assertHelp(GameEngineCard(game: game).environment(model), ["game.engine.info", "engine.info.intel"], absent: vulkan, "Intel")
        let arm = try home.installARM64Engine()
        var settings = BottleSettings(name: "Steam (Apple silicon)", engineID: arm.id)
        settings.renderer = .dxvk
        try FileManager.default.createDirectory(at: home.paths.bottle("Steam (Apple silicon)"), withIntermediateDirectories: true)
        try Bottle(url: home.paths.bottle("Steam (Apple silicon)"), settings: settings).save()
        model.reloadBottles()
        model.setEngineChoice(.appleSilicon, for: 620)
        defer { model.setEngineChoice(.automatic, for: 620) }
        try await assertHelp(GameEngineCard(game: game).environment(model), vulkan + ["engine.warning.appleSilicon"], "Apple Silicon")
    }
}
