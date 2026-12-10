import XCTest
@testable import TanninKit
@testable import TanninApp

final class SteamFirstStartFailureTests: XCTestCase {
    @MainActor
    func testSetupShowsTheFailedPageWhenSteamDoesNotStart() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        model.setupPage = .steamInstalling
        model.steamPollInterval = .milliseconds(50)
        let run = Task { await model.firstStartSteam(home.bottle) }
        for _ in 0..<100 where model.setupPage == .steamInstalling { try await Task.sleep(for: .milliseconds(30)) }
        run.cancel()
        XCTAssertEqual(model.setupPage, .steamFailed)
        XCTAssertEqual(model.steamFailedStep, .firstStart)
    }

    @MainActor
    func testSetupShowsTheFailedPageWhenTheBottleHasNoSteamProgram() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        var settings = home.bottle.settings
        settings.pins = []
        try Bottle(url: home.bottle.url, settings: settings).save()
        let model = home.model()
        model.setupPage = .steamInstalling
        model.steamPollInterval = .milliseconds(50)
        let run = Task { await model.firstStartSteam(try XCTUnwrap(model.steamBottle)) }
        for _ in 0..<100 where model.setupPage == .steamInstalling { try await Task.sleep(for: .milliseconds(30)) }
        run.cancel()
        XCTAssertEqual(model.setupPage, .steamFailed)
    }

    func testTheWaitForTheSteamWindowEndsAtTheLimitOrWhenSteamQuit() {
        let start = Date(timeIntervalSince1970: 0)
        XCTAssertEqual(AppModel.steamWait(started: start, now: start.addingTimeInterval(60), limit: 120, ready: false, startEnded: false, running: true), .wait)
        XCTAssertEqual(AppModel.steamWait(started: start, now: start.addingTimeInterval(60), limit: 120, ready: true, startEnded: false, running: true), .ready)
        XCTAssertEqual(AppModel.steamWait(started: start, now: start.addingTimeInterval(121), limit: 120, ready: false, startEnded: false, running: true), .failed)
        XCTAssertEqual(AppModel.steamWait(started: start, now: start.addingTimeInterval(60), limit: 120, ready: false, startEnded: true, running: false), .failed)
        XCTAssertEqual(AppModel.steamWait(started: start, now: start.addingTimeInterval(60), limit: 120, ready: false, startEnded: true, running: true), .wait)
    }

    func testABrokenSteamIsNotReady() {
        let start = Date(timeIntervalSince1970: 0)
        XCTAssertEqual(AppModel.steamWait(started: start, now: start.addingTimeInterval(60), limit: 120, ready: true, startEnded: false,
                                          running: true, broken: true), .failed)
    }

    @MainActor
    func testTheSignInWaitEndsWhenSteamQuits() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        model.setupPage = .signIn
        model.steamPollInterval = .milliseconds(50)
        model.steamQuietLimit = 0.2
        let wait = Task { await model.waitForSignIn() }
        for _ in 0..<60 where model.setupPage == .signIn { try await Task.sleep(for: .milliseconds(30)) }
        wait.cancel()
        XCTAssertEqual(model.setupPage, .steamFailed)
    }
}

final class RepairSteamTests: XCTestCase {
    @MainActor
    func testRepairDoesNotReinstallWhileSteamStillRuns() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let watcher = try home.startSteam(respawning: true)
        defer { home.stop(watcher); _ = try? Shell.capture("/usr/bin/pkill", ["-f", home.steamRoot.path]) }
        try await Task.sleep(for: .milliseconds(200))
        let model = home.model()
        model.setupPage = .done
        await model.refreshProcesses()
        XCTAssertTrue(model.steamRunning, "the stand-in Steam runs")
        await model.repairSteam().value
        XCTAssertNotEqual(model.setupPage, .steamInstalling)
        XCTAssertEqual(model.alert?.title, T("steam.repair.stopFailed"))
        XCTAssertFalse(model.steamRepairing)
    }
}
