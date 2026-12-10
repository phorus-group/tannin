import XCTest
@testable import TanninKit
@testable import TanninApp

final class ReportResultTests: XCTestCase {
    @MainActor
    func testReportAResultCarriesTheLastSessionAndTheLayerPlayUsed() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        var settings = home.bottle.settings
        settings.renderer = .dxvk
        settings.rendererExplicit = true
        try Bottle(url: home.bottle.url, settings: settings).save()
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let game = try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        model.runningGames[620] = Date().addingTimeInterval(-300)
        home.stop(game)
        await model.refreshProcesses()
        var opened: [URL] = []
        model.openInBrowser = { opened.append($0) }
        model.reportResult(try XCTUnwrap(model.game(620)))
        let items = URLComponents(url: try XCTUnwrap(opened.first), resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first { $0.name == "session" }?.value, "Played for 5 min through Tannin.")
        XCTAssertEqual(items.first { $0.name == "renderer" }?.value, "dxvk")
    }

    @MainActor
    func testTheReportNamesTheLayerTheLastSessionRanWithAfterAFallbackAndALaterChange() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        var settings = home.bottle.settings
        settings.renderer = .dxmt
        settings.rendererExplicit = true
        try Bottle(url: home.bottle.url, settings: settings).save()
        try home.install(appid: 620)
        try home.installWineStandIn(in: home.engine)
        let model = home.model()
        model.reloadLibrary()
        let game = try XCTUnwrap(model.game(620))
        model.play(game, withFriends: false)
        _ = try await home.runningSteamEnvironment()
        let process = try home.startGame()
        try await Task.sleep(for: .milliseconds(200))
        await model.refreshProcesses()
        home.stop(process)
        await model.refreshProcesses()
        settings.renderer = .dxvk
        try Bottle(url: home.bottle.url, settings: settings).save()
        model.reloadBottles()
        var opened: [URL] = []
        model.openInBrowser = { opened.append($0) }
        model.reportResult(game)
        let items = URLComponents(url: try XCTUnwrap(opened.first), resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first { $0.name == "renderer" }?.value, "wined3d", "the test engine has no DXMT, so the start fell back")
    }
}

final class SessionFactsTests: XCTestCase {
    func testTheLayerAndEngineComeFromTheHeaderOfTheLaunchLog() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: "facts-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let log = dir.appending(path: "1-Steam-steam.exe.log")
        try "# tannin x64-r24 bottle=Steam renderer=dxvk sync=msync\nline\n".write(to: log, atomically: true, encoding: .utf8)
        let facts = try XCTUnwrap(AppModel.launchFacts(fromLog: log))
        XCTAssertEqual(facts.renderer, "dxvk")
        XCTAssertEqual(facts.engine, "x64-r24")
    }

    @MainActor
    func testTheFactsOfOneSessionAreNotUsedForTheNext() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        model.recordLaunchFacts(620, renderer: "dxvk", engine: "x64-r24")
        for expected in ["dxvk", "wined3d"] {
            let game = try home.startGame()
            try await Task.sleep(for: .milliseconds(200))
            await model.refreshProcesses()
            home.stop(game)
            await model.refreshProcesses()
            XCTAssertEqual(SessionWatch.last(appid: 620, in: home.paths.logs)?.renderer, expected)
        }
    }
}
