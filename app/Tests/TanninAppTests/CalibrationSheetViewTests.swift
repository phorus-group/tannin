import SwiftUI
import XCTest
@testable import TanninKit
@testable import TanninApp

final class CalibrationSheetViewTests: XCTestCase {
    private let openKey = "calibrationMeasurementsOpen"

    override func tearDown() {
        AppDefaults.standard.removeObject(forKey: openKey)
        AppDefaults.standard.removeObject(forKey: MetalFXUpscaling.calibratingKey)
    }

    private func state(steady: Int, fps: Double) -> String {
        """
        phase steady
        paused 0
        wait 60 60
        steady \(steady) 20
        window 0 4
        second 0 6
        run 1
        failed 1 6
        agreed 0 2
        reason fps
        keep 0.97
        fps \(fps)
        measurement 1 fps 60.0 50.0 40.0 62.0 3.00 3.00 3.00 3.00

        """
    }

    private func samples(_ seconds: ClosedRange<Int>) -> String {
        seconds.map { second -> String in
            let step = second <= 60 ? 0 : second <= 84 ? (second - 61) / 6 + 1 : 0
            let measurement = second <= 84 ? 1 : 2
            return "\(second) 58.0 3.00 \(step == 2 || step == 3 ? 0 : 1) 1 1 1 \(measurement) \(step)\n"
        }.joined()
    }

    @MainActor
    func testTheSheetShowsWhatIsMeasuredAndKeepsTheMeasurementsOpen() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the sheet needs the accessibility permission")
        AppDefaults.standard.removeObject(forKey: openKey)
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let game = try XCTUnwrap(model.game(620))
        let folder = MetalFXUpscaling.folder(bottle: home.bottle.url, appid: 620)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let stateFile = folder.appending(path: "testgame.exe.state")
        try state(steady: 5, fps: 58).write(to: stateFile, atomically: true, encoding: .utf8)
        try samples(1...90).write(to: folder.appending(path: "testgame.exe.samples"), atomically: true, encoding: .utf8)
        model.runningGames[620] = Date()

        let sheet = RenderedView(CalibrationProgressSheet(game: game).environment(model), width: 700, height: 1200)
        defer { sheet.close() }
        try await sheet.settle()
        var texts = await sheet.texts()
        XCTAssertTrue(texts.contains(T("game.metalFX.check.averages", "61.0", "45.0")),
                      "a discarded measurement shows its average with and without MetalFX:\n\(texts)")
        XCTAssertTrue(texts.contains(T("game.metalFX.check.wait.again", 5, 20)), "the running wait shows its steady seconds:\n\(texts)")
        XCTAssertFalse(texts.contains(T("game.metalFX.data.chart")), "the measurements start closed")

        try state(steady: 9, fps: 61).write(to: stateFile, atomically: true, encoding: .utf8)
        try samples(1...94).write(to: folder.appending(path: "testgame.exe.samples"), atomically: true, encoding: .utf8)
        try await sheet.settle(1.5)
        texts = await sheet.texts()
        XCTAssertTrue(texts.contains(T("game.metalFX.check.wait.again", 9, 20)), "the sheet follows the state file:\n\(texts)")

        let all = await sheet.elements()
        let disclosure = try XCTUnwrap(all.first { $0.role == NSAccessibility.Role.disclosureTriangle.rawValue },
                                       "the sheet has a disclosure for the measurements")
        XCTAssertEqual(disclosure.label, T("game.metalFX.data"))
        let pressed = disclosure.press()
        XCTAssertTrue(pressed)
        texts = try await sheet.texts(waitingFor: T("game.metalFX.data.chart"))
        XCTAssertTrue(texts.contains(T("game.metalFX.data.chart")), "the chart shows once the measurements open:\n\(texts)")
        XCTAssertTrue(texts.contains(T("game.metalFX.data.check.with", 1, "60.0", "62.0", "3.2")), "the checks show:\n\(texts)")
        XCTAssertTrue(texts.contains("1:34"), "the newest second is in the table")
        XCTAssertTrue(AppDefaults.standard.bool(forKey: openKey), "the open state is saved")

        let again = RenderedView(CalibrationProgressSheet(game: game).environment(model), width: 700, height: 1200)
        defer { again.close() }
        let reopened = try await again.texts(waitingFor: T("game.metalFX.data.chart"))
        XCTAssertTrue(reopened.contains(T("game.metalFX.data.chart")), "a sheet opened again shows the measurements open")

        let found = try await sheet.element(T("game.metalFX.progress.measureNow"), waiting: 5)
        let measureNow = try XCTUnwrap(found)
        let measured = measureNow.press()
        XCTAssertTrue(measured)
        XCTAssertTrue(MetalFXUpscaling.measureRequested(appid: 620, bottle: home.bottle.url), "Measure Now asks DXMT to start")
    }
}
