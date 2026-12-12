import XCTest
@testable import TanninKit

final class MetalFXUpscalingTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!
    private var bottle: URL!

    override func setUp() {
        suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-metalfx-\(UUID().uuidString)"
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
        XCTAssertEqual(MetalFXUpscaling.parse("input 1728x1117\r\noutput 3456x2234\r\non 59.3\r\noff 59.9\r\nruns 2\r\n"),
                       .upscaled(with: 59.3, without: 59.9, input: "1728x1117", output: "3456x2234"),
                       "DXMT writes the file in text mode, with Windows line ends")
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
        let measuring = ["DXMT_METALFX_SPATIAL_SWAPCHAIN": "auto", "DXMT_METALFX_MEASURE_KEEP": "0.97",
                         "WINE_COMPATDB": "exe=steam:10;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\10"]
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
                                                    logicalMode: true),
                       ["DXMT_METALFX_SPATIAL_SWAPCHAIN": "auto", "WINE_LOGICAL_MODE": "1",
                        "WINE_COMPATDB": "exe=steam:10;dpi_aware=false"])

        MetalFXUpscaling.stopCalibration(id, defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.isCalibrating(id, defaults: defaults))
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: false,
                                                    logicalMode: true), [:], "a game without upscaling keeps the full mode")
        XCTAssertEqual(MetalFXUpscaling.environment(libraryID: id, appid: 10, defaults: defaults, supported: true, withFriends: false), [:])

        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        MetalFXUpscaling.setOverride(id, on: true, defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.isCalibrating(id, defaults: defaults), "setting the switch by hand ends the calibration")
        XCTAssertEqual(MetalFXUpscaling.folder(bottle: bottle, appid: 10), bottle.appending(path: "drive_c/tannin/metalfx/10"))
    }

    func testEachCalibratingGameGetsItsMeasurementFolderInItsOwnCompatdbRule() throws {
        for appid in [620, 730] { MetalFXUpscaling.startCalibration("steam:\(appid)", defaults: defaults) }
        let env = MetalFXUpscaling.calibrationEnvironment(appids: [730, 620], defaults: defaults, supported: true, logicalMode: true)
        XCTAssertNil(env[MetalFXUpscaling.measureVariable], "no measurement folder for every program of the bottle")
        XCTAssertEqual(env["WINE_COMPATDB"], """
            exe=steam:620;dpi_aware=false;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\620
            exe=steam:730;dpi_aware=false;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\730
            """)
        XCTAssertEqual(env[MetalFXUpscaling.keepVariable], "0.97")
        XCTAssertEqual(env[MetalFXUpscaling.variable], "auto")
        XCTAssertTrue(MetalFXUpscaling.measures(appid: 620, environment: env))
        XCTAssertTrue(MetalFXUpscaling.measures(appid: 730, environment: env))
        XCTAssertFalse(MetalFXUpscaling.measures(appid: 62, environment: env))

        let one = MetalFXUpscaling.environment(libraryID: "steam:620", appid: 620, defaults: defaults, supported: true, withFriends: false)
        XCTAssertNil(one[MetalFXUpscaling.measureVariable])
        XCTAssertEqual(one["WINE_COMPATDB"], "exe=steam:620;env=DXMT_METALFX_MEASURE=C:\\tannin\\metalfx\\620")
        XCTAssertTrue(MetalFXUpscaling.measures(appid: 620, environment: one))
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

    func testOnlyAnEngineWhoseDXMTMeasuresGetsTheControls() throws {
        let dll = bottle.appending(path: "engine/lib/wine/dxgi/dxmt/x86_64-windows/d3d11.dll")
        XCTAssertFalse(MetalFXUpscaling.engineSupports(engineDir: bottle.appending(path: "engine")), "no DXMT at all")
        try FileManager.default.createDirectory(at: dll.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("MZ DXMT_METALFX_SPATIAL_SWAPCHAIN d3d11.metalSpatialUpscaleFactor".utf8).write(to: dll)
        XCTAssertFalse(MetalFXUpscaling.engineSupports(engineDir: bottle.appending(path: "engine")), "a DXMT that only knows the fixed factor")
        try Data("MZ DXMT_METALFX_SPATIAL_SWAPCHAIN DXMT_METALFX_MEASURE_KEEP".utf8).write(to: dll)
        XCTAssertTrue(MetalFXUpscaling.engineSupports(engineDir: bottle.appending(path: "engine")))
        let arm = bottle.appending(path: "engine-arm64/lib/wine/dxgi/dxmt/aarch64-windows/d3d11.dll")
        try FileManager.default.createDirectory(at: arm.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(MetalFXUpscaling.keepVariable.utf8).write(to: arm)
        XCTAssertTrue(MetalFXUpscaling.engineSupports(engineDir: bottle.appending(path: "engine-arm64")))
    }

    func testTheResultsSayWhatTheMeasurementDecided() throws {
        XCTAssertNil(MetalFXUpscaling.macResult(defaults: defaults), "nothing before the first calibration")
        MetalFXUpscaling.save(.init(milliseconds: 1.38, width: 3456, height: 2234, refreshRate: 120), defaults: defaults)
        XCTAssertEqual(MetalFXUpscaling.macResult(defaults: defaults)?.milliseconds, 1.38)
        XCTAssertEqual(MetalFXUpscaling.macResult(defaults: defaults)?.on, false)
        defaults.set(true, forKey: MetalFXUpscaling.settingKey)
        XCTAssertEqual(MetalFXUpscaling.macResult(defaults: defaults)?.on, false, "the result is what the calibration chose")
        MetalFXUpscaling.save(.init(milliseconds: 0.5, width: 3456, height: 2234, refreshRate: 120), defaults: defaults)
        XCTAssertEqual(MetalFXUpscaling.macResult(defaults: defaults)?.on, true)

        let id = "steam:10"
        XCTAssertNil(MetalFXUpscaling.gameResult(id, defaults: defaults))
        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        try write("input 1728x1117\noutput 3456x2234\non 60.0\noff 58.8\nruns 2\n", appid: 10, program: "game.exe")
        MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults)
        XCTAssertEqual(MetalFXUpscaling.gameResult(id, defaults: defaults), .init(with: 60, without: 58.8, turnedOn: true))
        MetalFXUpscaling.setOverride(id, on: false, defaults: defaults)
        XCTAssertEqual(MetalFXUpscaling.gameResult(id, defaults: defaults), .init(with: 60, without: 58.8, turnedOn: nil),
                       "after the switch is set by hand only the numbers stay")
    }

    func testTheDetailsKeepEverythingTheMeasurementKnows() throws {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        MetalFXUpscaling.save(.init(milliseconds: 1.38, width: 3456, height: 2234, refreshRate: 120, gpu: "testgpu", date: date), defaults: defaults)
        let mac = try XCTUnwrap(MetalFXUpscaling.macDetails(defaults: defaults))
        XCTAssertEqual(mac.gpu, "testgpu")
        XCTAssertEqual(mac.date, date)
        XCTAssertEqual(mac.width, 3456)
        XCTAssertEqual(mac.refreshRate, 120)
        XCTAssertEqual(mac.limit, 100.0 / 120, accuracy: 0.0001)
        XCTAssertFalse(mac.on)
        XCTAssertFalse(mac.changedByHand)
        defaults.set(true, forKey: MetalFXUpscaling.settingKey)
        XCTAssertTrue(try XCTUnwrap(MetalFXUpscaling.macDetails(defaults: defaults)).changedByHand)

        let id = "steam:10"
        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        try write("input 1728x1117\r\noutput 3456x2234\r\non 60.0\r\noff 58.8\r\nruns 2\r\nrun 59.9 58.7 58.9 60.1\r\nrun 60.0 58.8 58.8 60.0\r\n",
                  appid: 10, program: "game.exe")
        MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults,
                                 context: .init(date: date, engine: "x64-r21", gpu: "testgpu", screen: "3456x2234", refreshRate: 120))
        let game = try XCTUnwrap(MetalFXUpscaling.gameDetails(id, defaults: defaults))
        XCTAssertEqual(game.date, date)
        XCTAssertEqual(game.engine, "x64-r21")
        XCTAssertEqual(game.gpu, "testgpu")
        XCTAssertEqual(game.screen, "3456x2234")
        XCTAssertEqual(game.refreshRate, 120)
        XCTAssertEqual(game.input, "1728x1117")
        XCTAssertEqual(game.output, "3456x2234")
        XCTAssertEqual(game.runs, [[59.9, 58.7, 58.9, 60.1], [60.0, 58.8, 58.8, 60.0]])
        XCTAssertEqual(game.with, 60.0)
        XCTAssertEqual(game.without, 58.8)
        XCTAssertEqual(game.turnedOn, true)
        XCTAssertNil(game.setByHand)
        XCTAssertEqual(MetalFXUpscaling.gameMeasurement(id, defaults: defaults),
                       .upscaled(with: 60, without: 58.8, input: "1728x1117", output: "3456x2234"))
        MetalFXUpscaling.setOverride(id, on: false, defaults: defaults)
        XCTAssertEqual(try XCTUnwrap(MetalFXUpscaling.gameDetails(id, defaults: defaults)).setByHand, false)
    }

    func testDXMTsStatusFileIsRead() throws {
        let measuring = try XCTUnwrap(MetalFXUpscaling.parseStatus(
            "phase measure\r\nwait 60 60\r\nsteady 20 20\r\nwindow 2 4\r\nsecond 3 6\r\nrun 3\r\nfailed 1 6\r\nagreed 1 2\r\nreason scene\r\n"))
        XCTAssertEqual(measuring.phase, .measure)
        XCTAssertEqual(measuring.window, .init(value: 2, limit: 4))
        XCTAssertEqual(measuring.second, .init(value: 3, limit: 6))
        XCTAssertEqual(measuring.run, 3)
        XCTAssertEqual(measuring.failed, .init(value: 1, limit: 6))
        XCTAssertEqual(measuring.agreed, .init(value: 1, limit: 2))
        XCTAssertEqual(measuring.reason, .scene)
        XCTAssertFalse(measuring.withMetalFX, "the second and third parts run without MetalFX")
        XCTAssertEqual(measuring.progress, 9.0 / 24, accuracy: 0.0001)

        let waiting = try XCTUnwrap(MetalFXUpscaling.parseStatus(
            "phase start\nwait 15 60\nsteady 4 20\nwindow 0 4\nsecond 0 6\nrun 0\nfailed 0 6\nagreed 0 2\n"))
        XCTAssertEqual(waiting.phase, .start)
        XCTAssertEqual(waiting.wait, .init(value: 15, limit: 60))
        XCTAssertNil(waiting.reason)
        XCTAssertEqual(waiting.progress, 0.25, accuracy: 0.0001)
        let steady = try XCTUnwrap(MetalFXUpscaling.parseStatus("phase steady\nwait 60 60\nsteady 5 20\nfailed 2 6\nagreed 0 2\nreason fps\n"))
        XCTAssertEqual(steady.progress, 0.25, accuracy: 0.0001)
        XCTAssertEqual(steady.reason, .frameRate)
        XCTAssertEqual(MetalFXUpscaling.parseStatus("phase stopped\nfailed 6 6\nagreed 0 2\nreason fps\n")?.phase, .stopped)
        XCTAssertNil(MetalFXUpscaling.parseStatus("input 1728x1117\noutput 3456x2234\non 60.0\noff 58.8\n"))
        XCTAssertNil(MetalFXUpscaling.parseStatus("phase later\n"))
    }

    func testTheGamePageReadsTheLiveStatusAndKeepsAStop() throws {
        let id = "steam:10"
        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        XCTAssertNil(MetalFXUpscaling.status(appid: 10, bottle: bottle))
        try write("phase steady\nwait 60 60\nsteady 1 20\nfailed 0 6\nagreed 0 2\n", appid: 10, program: "steamwebhelper.exe", ext: "state")
        try write("phase steady\nwait 60 60\nsteady 12 20\nfailed 0 6\nagreed 0 2\n", appid: 10, program: "game.exe", ext: "state")
        XCTAssertEqual(MetalFXUpscaling.status(appid: 10, bottle: bottle)?.steady, .init(value: 12, limit: 20), "Steam's own windows are not the game")

        XCTAssertNil(MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults, removeStatus: false),
                     "a status file is not a result")
        XCTAssertNotNil(MetalFXUpscaling.status(appid: 10, bottle: bottle), "collecting while the game runs keeps the status")

        try write("phase stopped\nwait 60 60\nsteady 0 20\nfailed 6 6\nagreed 0 2\nreason fps\n", appid: 10, program: "game.exe", ext: "state")
        XCTAssertFalse(MetalFXUpscaling.calibrationStopped(id, defaults: defaults))
        MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults)
        XCTAssertNil(MetalFXUpscaling.status(appid: 10, bottle: bottle), "the status goes with the session")
        XCTAssertTrue(MetalFXUpscaling.calibrationStopped(id, defaults: defaults))
        XCTAssertTrue(MetalFXUpscaling.isCalibrating(id, defaults: defaults), "the next play calibrates again")
        XCTAssertNil(MetalFXUpscaling.gameMeasurement(id, defaults: defaults), "nothing changed")
        MetalFXUpscaling.clearStopped(id, defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.calibrationStopped(id, defaults: defaults))

        try write("phase stopped\nfailed 6 6\nagreed 0 2\n", appid: 10, program: "game.exe", ext: "state")
        MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults)
        MetalFXUpscaling.stopCalibration(id, defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.calibrationStopped(id, defaults: defaults), "Stop Calibrating clears the stop")

        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        try write("phase stopped\nfailed 6 6\nagreed 0 2\n", appid: 10, program: "game.exe", ext: "state")
        try write("input 1728x1117\noutput 3456x2234\non 60.0\noff 58.8\nruns 2\n", appid: 10, program: "game.exe")
        MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.calibrationStopped(id, defaults: defaults), "a result is not a stop")
    }

    func testAGameInTheBackgroundShowsAsPausedAndCanBeToldToMeasureNow() throws {
        XCTAssertEqual(MetalFXUpscaling.parseStatus("phase steady\npaused 1\nsteady 7 20\n")?.paused, true)
        XCTAssertEqual(MetalFXUpscaling.parseStatus("phase steady\npaused 0\nsteady 7 20\n")?.paused, false)
        XCTAssertEqual(MetalFXUpscaling.parseStatus("phase steady\npaused 0\n")?.canMeasureNow, true)
        XCTAssertEqual(MetalFXUpscaling.parseStatus("phase start\npaused 0\n")?.canMeasureNow, true)
        XCTAssertEqual(MetalFXUpscaling.parseStatus("phase measure\npaused 0\n")?.canMeasureNow, false)
        XCTAssertEqual(MetalFXUpscaling.parseStatus("phase stopped\npaused 0\n")?.canMeasureNow, false)

        try write("phase steady\npaused 0\nsteady 7 20\n", appid: 10, program: "game.exe", ext: "state")
        let file = MetalFXUpscaling.folder(bottle: bottle, appid: 10).appending(path: "game.exe.state")
        let written = try XCTUnwrap(try FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date)
        XCTAssertEqual(MetalFXUpscaling.status(appid: 10, bottle: bottle, now: written.addingTimeInterval(1))?.paused, false)
        XCTAssertEqual(MetalFXUpscaling.status(appid: 10, bottle: bottle, now: written.addingTimeInterval(5))?.paused, true,
                       "a game that stopped drawing writes nothing")
        try write("phase done\npaused 0\ndecision on 61.2 61.4\n", appid: 10, program: "game.exe", ext: "state")
        XCTAssertEqual(MetalFXUpscaling.status(appid: 10, bottle: bottle, now: Date().addingTimeInterval(30))?.paused, false,
                       "DXMT stops writing once the calibration is done")
        try write("phase steady\npaused 0\nsteady 7 20\n", appid: 10, program: "game.exe", ext: "state")

        XCTAssertTrue(MetalFXUpscaling.measureNow(appid: 10, bottle: bottle))
        XCTAssertTrue(FileManager.default.fileExists(atPath: MetalFXUpscaling.folder(bottle: bottle, appid: 10).appending(path: "game.exe.start").path),
                      "DXMT looks for <program>.start")
        XCTAssertTrue(MetalFXUpscaling.measureRequested(appid: 10, bottle: bottle))
        try FileManager.default.removeItem(at: MetalFXUpscaling.folder(bottle: bottle, appid: 10).appending(path: "game.exe.start"))
        XCTAssertFalse(MetalFXUpscaling.measureRequested(appid: 10, bottle: bottle), "DXMT deletes the request when it starts measuring")
        MetalFXUpscaling.collect(appid: 10, libraryID: "steam:10", bottle: bottle, defaults: defaults)
        XCTAssertFalse(MetalFXUpscaling.measureNow(appid: 10, bottle: bottle), "nothing to start without a game that measures")
    }

    private func write(_ text: String, appid: Int, program: String, ext: String = "txt") throws {
        let folder = MetalFXUpscaling.folder(bottle: bottle, appid: appid)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try text.write(to: folder.appending(path: "\(program).\(ext)"), atomically: true, encoding: .utf8)
    }

    func testStopCalibratingAsksDXMTToStopAndKeepsNoLateResult() throws {
        let id = "steam:10"
        MetalFXUpscaling.startCalibration(id, defaults: defaults)
        let folder = MetalFXUpscaling.folder(bottle: bottle, appid: 10)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try "phase measure\npaused 0\n".write(to: folder.appending(path: "game.exe.state"), atomically: true, encoding: .utf8)
        MetalFXUpscaling.stopCalibrating(id, appid: 10, bottle: bottle, defaults: defaults)
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appending(path: "game.exe.stop").path))
        XCTAssertFalse(MetalFXUpscaling.isCalibrating(id, defaults: defaults))
        try write("input 1728x1117\noutput 3456x2234\non 60.0\noff 58.8\nruns 2\n", appid: 10, program: "game.exe")
        XCTAssertNil(MetalFXUpscaling.collect(appid: 10, libraryID: id, bottle: bottle, defaults: defaults))
        XCTAssertNil(MetalFXUpscaling.gameMeasurement(id, defaults: defaults))
    }

}

final class CalibrationDataTests: XCTestCase {
    func testEachSecondDXMTWroteIsRead() {
        let samples = MetalFXUpscaling.parseSamples("1 58.3 3.10 1 1 0 0 1 0\n2 57.9 3.05 0 1 1 1 1 2\n3 12.0 1.00 1 0 0 0 1 -1\nbroken line\n")
        XCTAssertEqual(samples.count, 3)
        XCTAssertEqual(samples[1], MetalFXUpscaling.CalibrationSample(second: 2, fps: 57.9, passes: 3.05, metalFX: false, heavy: true, steady: true,
                                                                     counted: true, measurement: 1, step: 2))
        XCTAssertEqual(samples[2].step, -1)
    }

    func testOnlyTheSecondsOfTheNewestSessionAreRead() {
        let samples = MetalFXUpscaling.parseSamples("1 58.3 3.10 1 1 0 0 1 0\n2 57.9 3.05 1 1 1 0 1 0\n3 57.0 3.05 1 1 1 0 1 0\n1 40.0 2.00 1 1 0 0 1 0\n2 41.0 2.00 1 1 1 0 1 0\n")
        XCTAssertEqual(samples.map(\.second), [1, 2])
        XCTAssertEqual(samples.map(\.fps), [40.0, 41.0])
    }

    func testTheStateCarriesEveryMeasurementAndTheDecision() throws {
        let status = try XCTUnwrap(MetalFXUpscaling.parseStatus("""
        phase done
        keep 0.97
        fps 58.3
        measurement 1 fps 60.0 47.0 46.8 50.0 3.00 3.10 3.00 3.05
        measurement 2 kept 60.0 47.0 46.8 59.0 3.00 3.10 3.00 3.05 on
        measurement 3 scene 60.0 47.0 46.8 59.0 2.00 3.10 3.00 3.05
        decision on 59.5 46.9
        """))
        XCTAssertEqual(status.phase, .done)
        XCTAssertEqual(status.fps, 58.3)
        XCTAssertEqual(status.keepRatio, 0.97)
        XCTAssertEqual(status.measurements.map(\.number), [1, 2, 3])
        XCTAssertEqual(status.measurements.map(\.result), [.frameRate, .kept, .scene])
        XCTAssertEqual(status.measurements[1].fps, [60.0, 47.0, 46.8, 59.0])
        XCTAssertEqual(status.measurements[1].vote, true)
        XCTAssertEqual(status.measurements[1].with, 59.5, accuracy: 0.001)
        XCTAssertEqual(status.measurements[1].without, 46.9, accuracy: 0.001)
        XCTAssertEqual(status.measurements[0].withApart, 10.0 / 60.0, accuracy: 0.001)
        XCTAssertFalse(status.measurements[0].withSteady)
        XCTAssertTrue(status.measurements[0].withoutSteady)
        XCTAssertEqual(status.measurements[2].passesApart, 1.1 / 3.1, accuracy: 0.001)
        XCTAssertFalse(status.measurements[2].passesSteady)
        XCTAssertEqual(status.decision, .upscaled(on: true, with: 59.5, without: 46.9))
    }
}
