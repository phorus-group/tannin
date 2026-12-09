import XCTest
@testable import TanninKit

final class MetalFXUpscalingTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!
    private var bottle: URL!

    override func setUp() {
        suite = "tannin-metalfx-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        bottle = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/tannin-metalfx-\(UUID().uuidString)")
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: bottle)
    }

    func testTheMacIsOnWhenTheUpscalerFitsInATenthOfARefresh() {
        XCTAssertTrue(MetalFXUpscaling.choice(for: .init(milliseconds: 0.8, width: 3456, height: 2234, refreshRate: 120)))
        XCTAssertFalse(MetalFXUpscaling.choice(for: .init(milliseconds: 0.9, width: 3456, height: 2234, refreshRate: 120)))
        XCTAssertTrue(MetalFXUpscaling.choice(for: .init(milliseconds: 1.6, width: 2880, height: 1800, refreshRate: 60)))
        XCTAssertFalse(MetalFXUpscaling.choice(for: .init(milliseconds: 1.7, width: 2880, height: 1800, refreshRate: 60)))
    }

    func testAGameKeepsMetalFXOnlyWhenItCostsNoFrames() {
        XCTAssertEqual(MetalFXUpscaling.choice(for: .upscaled(with: 119, without: 120, input: "1728x1117", output: "3456x2234")), true)
        XCTAssertEqual(MetalFXUpscaling.choice(for: .upscaled(with: 100, without: 120, input: "1728x1117", output: "3456x2234")), false)
        XCTAssertNil(MetalFXUpscaling.choice(for: .fullResolution("3456x2234")))
    }

    func testDXMTsMeasurementFileIsRead() {
        XCTAssertEqual(MetalFXUpscaling.parse("input 1728x1117\noutput 3456x2234\non 132.4\noff 190.2\n"),
                       .upscaled(with: 132.4, without: 190.2, input: "1728x1117", output: "3456x2234"))
        XCTAssertEqual(MetalFXUpscaling.parse("full 3456x2234\n"), .fullResolution("3456x2234"))
        XCTAssertNil(MetalFXUpscaling.parse("on 1\n"))
    }

    func testTheGeneralSettingStartsFromWhatTheGPUSupportsAndThenFromTheMeasurement() {
        XCTAssertTrue(MetalFXUpscaling.isOn(defaults: defaults, supported: true))
        XCTAssertFalse(MetalFXUpscaling.isOn(defaults: defaults, supported: false))
        MetalFXUpscaling.save(.init(milliseconds: 3, width: 3456, height: 2234, refreshRate: 120), defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.isOn(defaults: defaults, supported: true))
        XCTAssertEqual(MetalFXUpscaling.macMeasurement(defaults: defaults)?.milliseconds, 3)
        MetalFXUpscaling.save(.init(milliseconds: 0.5, width: 3456, height: 2234, refreshRate: 120), defaults: defaults)
        XCTAssertTrue(MetalFXUpscaling.isOn(defaults: defaults, supported: true))
        XCTAssertFalse(MetalFXUpscaling.isOn(defaults: defaults, supported: false), "a GPU without MetalFX never gets it")
        defaults.set(false, forKey: MetalFXUpscaling.settingKey)
        XCTAssertFalse(MetalFXUpscaling.isOn(defaults: defaults, supported: true))
    }

    func testAGameFollowsItsSwitchThenItsMeasurementThenTheGeneralSetting() throws {
        let id = "steam:10"
        XCTAssertTrue(MetalFXUpscaling.isOn(id, defaults: defaults, supported: true))
        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        try write("input 1728x1117\noutput 3456x2234\non 100.0\noff 120.0\nruns 2\n", appid: 10, program: "game.exe")
        try write("full 1280x800\n", appid: 10, program: "steamwebhelper.exe")
        XCTAssertEqual(MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults),
                       .upscaled(with: 100, without: 120, input: "1728x1117", output: "3456x2234"))
        XCTAssertFalse(FileManager.default.fileExists(atPath: MetalFXUpscaling.folder(bottle: bottle, appid: 10).appending(path: "game.exe.txt").path))
        XCTAssertFalse(MetalFXUpscaling.isCalibrating(id, defaults: defaults), "a clean result ends the calibration")
        XCTAssertFalse(MetalFXUpscaling.isOn(id, defaults: defaults, supported: true))
        XCTAssertTrue(MetalFXUpscaling.isOn("steam:20", defaults: defaults, supported: true))

        MetalFXUpscaling.setOverride(id, on: true, defaults: defaults)
        XCTAssertTrue(MetalFXUpscaling.isOn(id, defaults: defaults, supported: true))
        defaults.set(false, forKey: MetalFXUpscaling.settingKey)
        XCTAssertTrue(MetalFXUpscaling.isOn(id, defaults: defaults, supported: true))
        XCTAssertFalse(MetalFXUpscaling.isOn("steam:20", defaults: defaults, supported: true))
    }

    func testNothingIsMeasuredUntilThePlayerChoosesCalibrate() throws {
        let id = "steam:10"
        let measuring = ["DXMT_METALFX_SPATIAL_SWAPCHAIN": "auto", "DXMT_METALFX_MEASURE": "C:\\tannin\\metalfx\\10",
                         "DXMT_METALFX_MEASURE_KEEP": "0.97"]
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: false),
                       ["DXMT_METALFX_SPATIAL_SWAPCHAIN": "auto"])
        defaults.set(false, forKey: MetalFXUpscaling.settingKey)
        MetalFXUpscaling.setOverride(id, on: false, defaults: defaults)
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: false), [:])

        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        XCTAssertTrue(MetalFXUpscaling.isCalibrating(id, defaults: defaults))
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: false), measuring)
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: true),
                       ["DXMT_METALFX_SPATIAL_SWAPCHAIN": "auto"])
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: false, withFriends: false), [:])

        XCTAssertNil(MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults))
        XCTAssertTrue(MetalFXUpscaling.isCalibrating(id, defaults: defaults), "a session without a clean result tries again at the next play")
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: false), measuring)

        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: true,
                                                    logicalScale: 2),
                       ["DXMT_METALFX_SPATIAL_SWAPCHAIN": "auto", "WINE_LOGICAL_MODE_SCALE": "2"])
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: true,
                                                    logicalScale: 1.5)["WINE_LOGICAL_MODE_SCALE"], "1.5")

        MetalFXUpscaling.stopCalibration(id, defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.isCalibrating(id, defaults: defaults))
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: false,
                                                    logicalScale: 2), [:], "a game without upscaling keeps the full mode")
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: false), [:])

        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        MetalFXUpscaling.setOverride(id, on: true, defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.isCalibrating(id, defaults: defaults), "setting the switch by hand ends the calibration")
        XCTAssertEqual(MetalFXUpscaling.folder(bottle: bottle, appid: 10), bottle.appending(path: "drive_c/tannin/metalfx/10"))
    }

    func testOnlyAGameThatStartsOnDXMTIsUpscaled() throws {
        func entry(_ renderer: String) throws -> GameDBEntry {
            try JSONDecoder().decode(GameDBEntry.self, from: Data("""
                {"id": "testgame", "title": "testgame", "steam_appid": 10, "status": "verified-local", "renderer": "\(renderer)"}
                """.utf8))
        }
        var settings = BottleSettings(name: "Steam", engineID: "e")
        settings.renderer = .dxmt
        XCTAssertTrue(MetalFXUpscaling.applies(entry: nil, settings: settings, osMajor: 27))
        XCTAssertTrue(MetalFXUpscaling.applies(entry: try entry("dxmt"), settings: settings, osMajor: 27))
        XCTAssertFalse(MetalFXUpscaling.applies(entry: try entry("d3dmetal"), settings: settings, osMajor: 27))
        XCTAssertFalse(MetalFXUpscaling.applies(entry: try entry("dxvk"), settings: settings, osMajor: 27))
        settings.rendererExplicit = true
        XCTAssertTrue(MetalFXUpscaling.applies(entry: try entry("d3dmetal"), settings: settings, osMajor: 27))
        settings.renderer = .dxvk
        XCTAssertFalse(MetalFXUpscaling.applies(entry: nil, settings: settings, osMajor: 27))
    }

    private func write(_ text: String, appid: Int, program: String) throws {
        let folder = MetalFXUpscaling.folder(bottle: bottle, appid: appid)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try text.write(to: folder.appending(path: "\(program).txt"), atomically: true, encoding: .utf8)
    }
}
