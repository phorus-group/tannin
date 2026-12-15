import SwiftUI
import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationSheetViewTests: XCTestCase {
    private let openKey = "calibrationMeasurementsOpen"
    private let game = MetalFXUpscaling.Game.steam(620)

    override func tearDown() {
        for key in [openKey, MetalFXUpscaling.runningKey, MetalFXUpscaling.gamesKey, MetalFXUpscaling.gameHandKey, MetalFXUpscaling.macKey, MetalFXUpscaling.defaultHandKey] {
            AppDefaults.standard.removeObject(forKey: key)
        }
    }

    private func step(_ scale: RenderScale, _ screen: GameScreen, fps: Double, gpu: Double) -> StepResult {
        let size = scale.size(of: screen.size)
        return StepResult(scale: scale, size: size, window: screen.size, screen: screen.size, scene: size, fps: fps, low: fps - 5, gpu: gpu)
    }

    @MainActor
    private func home() throws -> (TestSteamHome, AppModel, GameScreen) {
        let home = try TestSteamHome()
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let screen = try XCTUnwrap(model.gameScreen(game))
        return (home, model, screen)
    }

    @MainActor
    func testEverySettingsPaneFitsOnTheSmallestMacBook() throws {
        let (home, model, _) = try home()
        defer { home.tearDown() }
        for tab in [SettingsTab.general, .graphics, .engine, .updates, .advanced] {
            model.settingsTab = tab
            let host = NSHostingController(rootView: SettingsView().environment(model))
            let window = NSWindow(contentViewController: host)
            window.orderFrontRegardless()
            defer { window.close() }
            RunLoop.main.run(until: Date().addingTimeInterval(0.6))
            XCTAssertLessThan(window.frame.height, 560, "\(tab)")
        }
    }

    @MainActor
    func testTheSheetShowsEachMeasuredResolutionAndOffersTheNextOne() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the sheet needs the accessibility permission")
        let (home, model, screen) = try home()
        defer { home.tearDown() }
        let defaults = AppDefaults.standard
        MetalFXUpscaling.startCalibration(game.id, screen: screen, context: .init(engine: "", gpu: ""), defaults: defaults)
        MetalFXUpscaling.add(step(screen.most, screen, fps: 18.2, gpu: 55.1), to: game.id, screens: [screen], defaults: defaults)
        let next = try XCTUnwrap(MetalFXUpscaling.running(game.id, defaults: defaults)?.next)
        let folder = MetalFXUpscaling.folder(bottle: home.bottle.url, game: game)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let state = folder.appending(path: "testgame.exe.state")
        try "phase done\n".write(to: state, atomically: true, encoding: .utf8)
        model.runningGames[620] = Date()
        let sheet = RenderedView(CalibrationProgressSheet(game: game, name: "testgame").environment(model), width: 700, height: 1200)
        defer { sheet.close() }
        try await sheet.settle()
        var texts = await sheet.texts()
        XCTAssertTrue(texts.contains(T("game.metalFX.check.done", "18.2", "55.1", 30)), "the measured step shows its numbers:\n\(texts)")
        XCTAssertTrue(texts.contains(T("game.metalFX.check.slow")))
        let restart = T("game.metalFX.next.restart", UpscalingText.size(next.size(of: screen.size)))
        let button = try await sheet.element(restart, waiting: 5)
        XCTAssertNotNil(button, "the next step has its button:\n\(texts)")

        try "phase steady\npaused 0\nwait 60 60\nsteady 9 20\nwindow 0 3\nsecond 0 10\nnow 61.2\n".write(to: state, atomically: true, encoding: .utf8)
        try (1...94).map { "\($0) 58.0 33.00 16.00 17.0 1 1 0 1728x1117 1728x1117\n" }.joined()
            .write(to: folder.appending(path: "testgame.exe.samples"), atomically: true, encoding: .utf8)
        try await sheet.settle(1.5)
        texts = await sheet.texts()
        XCTAssertTrue(texts.contains(T("game.metalFX.line.steady", UpscalingText.size(next.size(of: screen.size)), 9, 20, "61")), "the sheet follows the state file:\n\(texts)")
        XCTAssertFalse(texts.contains(T("game.metalFX.data.chart")), "the measurements start closed")
        let found1 = await sheet.elements().first { $0.role == NSAccessibility.Role.disclosureTriangle.rawValue }
        let disclosure = try XCTUnwrap(found1)
        XCTAssertEqual(disclosure.label, T("game.metalFX.data"))
        XCTAssertTrue(disclosure.press())
        texts = try await sheet.texts(waitingFor: T("game.metalFX.data.chart"))
        XCTAssertTrue(texts.contains("1:34"), "the newest second is in the table:\n\(texts)")
        XCTAssertTrue(AppDefaults.standard.bool(forKey: openKey), "the open state is saved")
        let found2 = try await sheet.element(T("game.metalFX.progress.measureNow"), waiting: 5)
        let measureNow = try XCTUnwrap(found2)
        XCTAssertTrue(measureNow.press())
        XCTAssertTrue(MetalFXUpscaling.measureRequested(game, bottle: home.bottle.url), "Measure Now asks DXMT to start")
    }

    @MainActor
    func testAdvancedStartsClosedAndShowsBeforeAfterAndTheValueInUse() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the view needs the accessibility permission")
        let (home, model, screen) = try home()
        defer { home.tearDown() }
        let defaults = AppDefaults.standard
        MetalFXUpscaling.startCalibration(game.id, screen: screen, context: .init(engine: "", gpu: ""), defaults: defaults)
        MetalFXUpscaling.add(step(screen.most, screen, fps: 61, gpu: 12), to: game.id, screens: [screen], defaults: defaults)
        XCTAssertEqual(MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)?.chosen, screen.most)
        let view = RenderedView(UpscalingSwitch(game: game, name: "testgame", ready: true).environment(model), width: 600, height: 900)
        defer { view.close() }
        try await view.settle()
        var texts = await view.texts()
        XCTAssertFalse(texts.contains(T("metalFX.advanced.before")), "Advanced starts closed:\n\(texts)")
        let found3 = await view.elements().first { $0.role == NSAccessibility.Role.disclosureTriangle.rawValue }
        let disclosure = try XCTUnwrap(found3)
        XCTAssertTrue(disclosure.press())
        texts = try await view.texts(waitingFor: T("metalFX.advanced.hint"))
        for key in ["metalFX.advanced.before", "metalFX.advanced.after", "metalFX.advanced.now", "metalFX.advanced.source.game"] {
            XCTAssertTrue(texts.contains(T(key)), "\(key) is missing:\n\(texts)")
        }
        model.setUpscalingScale(game, .half.times(screen.most), screen: screen)
        XCTAssertEqual(model.upscalingSetting(game)?.source, .gameByHand)
        try await view.settle(1)
        let found4 = try await view.element(T("metalFX.advanced.calibrated"), waiting: 5)
        let calibrated = try XCTUnwrap(found4)
        XCTAssertTrue(calibrated.press())
        XCTAssertEqual(model.upscalingSetting(game), .init(scale: screen.most, source: .game), "the way back to the calibrated value")
        try await view.settle(1)
        let found5 = try await view.element(T("metalFX.advanced.default"), waiting: 5)
        let standard = try XCTUnwrap(found5)
        XCTAssertTrue(standard.press())
        XCTAssertEqual(model.upscalingSetting(game), MetalFXUpscaling.macSetting(screen, defaults: defaults), "the way back to the default")
    }
}
