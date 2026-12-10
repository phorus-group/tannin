import XCTest
@testable import TanninKit

@MainActor
final class BackgroundUpdatesTests: XCTestCase {
    private var suite = ""
    private var defaults: UserDefaults!

    override func setUpWithError() throws {
        suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-background-\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    final class FakeLoginService: LoginItemService {
        var status: LoginItemStatus = .notRegistered
        var registered = 0, unregistered = 0
        func register() throws { registered += 1; status = .enabled }
        func unregister() throws { unregistered += 1; status = .notRegistered }
    }

    func testStartAtLoginAndSilentInstallAreOnByDefault() {
        XCTAssertTrue(AppSettings.startsAtLogin(defaults))
        XCTAssertTrue(AppSettings.installsUpdates(defaults))
        XCTAssertEqual(AppSettings.installUpdatesKey, "SUAutomaticallyUpdate")
        defaults.set(false, forKey: AppSettings.installUpdatesKey)
        XCTAssertFalse(AppSettings.installsUpdates(defaults))
    }

    func testTheFirstRunRegistersTheLoginItemOnceAndTheSwitchTurnsItOffAndOn() throws {
        let service = FakeLoginService()
        LoginItem.setUpOnFirstRun(defaults: defaults, service: service)
        XCTAssertEqual(service.registered, 1)
        XCTAssertTrue(LoginItem.isOn(service))
        try LoginItem.set(false, defaults: defaults, service: service)
        XCTAssertEqual(service.unregistered, 1)
        XCTAssertFalse(LoginItem.isOn(service))
        LoginItem.setUpOnFirstRun(defaults: defaults, service: service)
        XCTAssertEqual(service.registered, 1, "a later start keeps the person's choice")
        try LoginItem.set(true, defaults: defaults, service: service)
        XCTAssertEqual(service.registered, 2)
        XCTAssertTrue(AppSettings.startsAtLogin(defaults))
    }

    func testOnlyALoginStartOrARelaunchFromTheMenuBarStartsInTheMenuBar() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        XCTAssertTrue(LaunchMode.menuBarOnly(launchedAsLoginItem: true, relaunchMark: nil, now: now))
        XCTAssertFalse(LaunchMode.menuBarOnly(launchedAsLoginItem: false, relaunchMark: nil, now: now), "Finder, Launchpad, open")
        XCTAssertTrue(LaunchMode.menuBarOnly(launchedAsLoginItem: false, relaunchMark: now.addingTimeInterval(-30), now: now))
        XCTAssertFalse(LaunchMode.menuBarOnly(launchedAsLoginItem: false, relaunchMark: now.addingTimeInterval(-3_600), now: now),
                       "a mark from an update that never relaunched")
    }

    func testAMenuBarStartHasNoWindowNoDockIconAndKeepsRunning() {
        XCTAssertEqual(AppSettings.activationPolicy(menuBarIcon: false, dockSetting: true, mainWindowOpen: false, menuBarStart: true), .accessory)
        XCTAssertEqual(AppSettings.activationPolicy(menuBarIcon: true, dockSetting: true, mainWindowOpen: false, menuBarStart: true), .accessory)
        XCTAssertEqual(AppSettings.activationPolicy(menuBarIcon: false, dockSetting: true, mainWindowOpen: true, menuBarStart: true), .regular)
        XCTAssertEqual(AppSettings.activationPolicy(menuBarIcon: false, dockSetting: true, mainWindowOpen: false, menuBarStart: false), .regular)
        XCTAssertTrue(AppSettings.showsMenuBarIcon(setting: false, menuBarStart: true))
        XCTAssertFalse(AppSettings.showsMenuBarIcon(setting: false, menuBarStart: false))
        XCTAssertFalse(AppSettings.quitsWithLastWindow(menuBarIcon: false, menuBarStart: true))
        XCTAssertTrue(AppSettings.quitsWithLastWindow(menuBarIcon: false, menuBarStart: false))
        XCTAssertFalse(AppSettings.startsSteam(enabled: true, steamInstalled: true, steamRunning: false, setupOpen: false, menuBarStart: true),
                       "the Steam window is a window too")
    }

    func testTheUpdateWaitsWhileAGameRunsThenInstallsOnce() {
        var gameRunning = true
        var installs = 0
        let install = QuietInstall(defaults: defaults, gameRunning: { gameRunning }, menuBarOnly: { true }, poll: 0)
        XCTAssertTrue(install.updateReady { installs += 1 })
        XCTAssertEqual(installs, 0)
        install.check()
        XCTAssertEqual(installs, 0)
        XCTAssertNil(LaunchMode.relaunchMark(defaults))
        gameRunning = false
        install.check()
        XCTAssertEqual(installs, 1)
        install.check()
        XCTAssertEqual(installs, 1)
    }

    func testTheUpdateInstallsAtOnceWhenNoGameRuns() {
        var installs = 0
        let install = QuietInstall(defaults: defaults, gameRunning: { false }, menuBarOnly: { false }, poll: 0)
        XCTAssertTrue(install.updateReady { installs += 1 })
        XCTAssertEqual(installs, 1)
    }

    func testARelaunchAskedFromTheUpdateWindowAlsoWaitsForTheGame() {
        var gameRunning = true
        var relaunches = 0
        let install = QuietInstall(defaults: defaults, gameRunning: { gameRunning }, menuBarOnly: { false }, poll: 0)
        XCTAssertTrue(install.postponeRelaunch { relaunches += 1 })
        gameRunning = false
        install.check()
        XCTAssertEqual(relaunches, 1)
        XCTAssertFalse(install.postponeRelaunch { relaunches += 1 })
        XCTAssertEqual(relaunches, 1, "Sparkle relaunches by itself when nothing is postponed")
    }

    func testTheRelaunchGoesBackToTheMenuBarWhenTanninWasThere() {
        let now = Date()
        var installs = 0
        QuietInstall(defaults: defaults, gameRunning: { false }, menuBarOnly: { true }, poll: 0).updateReady { installs += 1 }
        XCTAssertEqual(installs, 1)
        XCTAssertTrue(LaunchMode.menuBarOnly(launchedAsLoginItem: false, relaunchMark: LaunchMode.takeRelaunchMark(defaults), now: now))
        XCTAssertNil(LaunchMode.relaunchMark(defaults), "the mark is used once")

        QuietInstall(defaults: defaults, gameRunning: { false }, menuBarOnly: { false }, poll: 0).updateReady { installs += 1 }
        XCTAssertFalse(LaunchMode.menuBarOnly(launchedAsLoginItem: false, relaunchMark: LaunchMode.takeRelaunchMark(defaults), now: now))
    }

    func testAProcessInASteamGameFolderOfABottleCountsAsAGame() throws {
        let prefix = FileManager.default.temporaryDirectory.appending(path: "tannin-update-game-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: prefix) }
        let game = prefix.appending(path: "drive_c/Program Files (x86)/Steam/steamapps/common/testname")
        let other = prefix.appending(path: "drive_c/Program Files (x86)/Steam")
        try FileManager.default.createDirectory(at: game, withIntermediateDirectories: true)
        XCTAssertFalse(QuietInstall.gameRunning(inPrefixes: [prefix]))

        let steam = Process()
        steam.executableURL = URL(fileURLWithPath: "/bin/sleep")
        steam.arguments = ["30"]
        steam.currentDirectoryURL = other
        try steam.run()
        defer { steam.terminate() }
        Thread.sleep(forTimeInterval: 0.2)
        XCTAssertFalse(QuietInstall.gameRunning(inPrefixes: [prefix]), "Steam alone is no game")

        let running = Process()
        running.executableURL = URL(fileURLWithPath: "/bin/sleep")
        running.arguments = ["30"]
        running.currentDirectoryURL = game
        try running.run()
        defer { running.terminate() }
        Thread.sleep(forTimeInterval: 0.2)
        XCTAssertTrue(QuietInstall.gameRunning(inPrefixes: [prefix]))
    }
}
