import XCTest
@testable import TanninKit

final class AppSettingsTests: XCTestCase {
    override func tearDown() {
        AppSettings.defaults.removeObject(forKey: AppSettings.detailedLogsKey)
    }

    private func engine(root: URL) throws -> InstalledEngine {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Tests/Fixtures/highball-engines/engine-manifest.json")
        try FileManager.default.createDirectory(at: root.appending(path: "frameworks/renderer/dxmt/wine"), withIntermediateDirectories: true)
        return InstalledEngine(manifest: try EngineManifest.load(from: url), root: root)
    }

    func testDetailedLogsTurnOnTheEngineDebugMessages() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "tannin-settings-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let bottle = Bottle(url: root.appending(path: "bottle"), settings: BottleSettings(name: "testname", engineID: "e"))
        let engine = try engine(root: root)
        XCTAssertEqual(try bottle.environment(engine: engine)["WINEDEBUG"], "fixme-all")
        AppSettings.defaults.set(true, forKey: AppSettings.detailedLogsKey)
        XCTAssertEqual(try bottle.environment(engine: engine)["WINEDEBUG"], "warn+all,fixme+all,+loaddll,+seh")
    }

    func testSteamStartsWithTheAppOnlyWhenItIsInstalledAndIdle() {
        XCTAssertTrue(AppSettings.startsSteam(enabled: true, steamInstalled: true, steamRunning: false, setupOpen: false))
        XCTAssertFalse(AppSettings.startsSteam(enabled: false, steamInstalled: true, steamRunning: false, setupOpen: false))
        XCTAssertFalse(AppSettings.startsSteam(enabled: true, steamInstalled: false, steamRunning: false, setupOpen: false))
        XCTAssertFalse(AppSettings.startsSteam(enabled: true, steamInstalled: true, steamRunning: true, setupOpen: false))
        XCTAssertFalse(AppSettings.startsSteam(enabled: true, steamInstalled: true, steamRunning: false, setupOpen: true))
    }

    func testSteamQuitsWithTheAppOnlyWhenTheSettingIsOn() {
        XCTAssertTrue(AppSettings.quitsSteam(enabled: true, steamRunning: true))
        XCTAssertFalse(AppSettings.quitsSteam(enabled: false, steamRunning: true))
        XCTAssertFalse(AppSettings.quitsSteam(enabled: true, steamRunning: false))
    }

    func testTheGameListUpdatesOnceADay() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        XCTAssertTrue(AppSettings.gameListUpdateDue(enabled: true, last: nil, now: now))
        XCTAssertTrue(AppSettings.gameListUpdateDue(enabled: true, last: now.addingTimeInterval(-86_401), now: now))
        XCTAssertFalse(AppSettings.gameListUpdateDue(enabled: true, last: now.addingTimeInterval(-3_600), now: now))
        XCTAssertFalse(AppSettings.gameListUpdateDue(enabled: false, last: nil, now: now))
    }

    func testTheUpdateSettingIsTheOneSparkleReads() {
        XCTAssertEqual(AppSettings.checkUpdatesKey, "SUEnableAutomaticChecks")
    }
}

final class SmokeDefaultsTests: XCTestCase {
    func testASmokeCopyOfTheAppKeepsItsSettingsInItsOwnDomain() {
        XCTAssertTrue(AppSettings.defaults(bundleID: "app.tannin.Tannin.smoke") === AppDefaults.standard)
        XCTAssertTrue(AppSettings.defaults(bundleID: "app.tannin.Tannin") === AppDefaults.standard)
        XCTAssertFalse(AppSettings.defaults(bundleID: "com.apple.dt.xctest.tool", environment: [:]) === AppDefaults.standard)
        XCTAssertTrue(AppSettings.defaults(bundleID: "com.apple.dt.xctest.tool") === AppDefaults.standard)
    }
}
