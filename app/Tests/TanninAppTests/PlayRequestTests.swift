import XCTest
@testable import TanninKit
@testable import TanninApp

final class PlayRequestTests: XCTestCase {
    private func link(_ target: PlayLink.Target, _ request: String, paths: TanninPaths) -> URL {
        var link = URLComponents(url: PlayLink.url(for: target, token: PlayLink.token(in: paths)), resolvingAgainstBaseURL: false)!
        link.queryItems = (link.queryItems ?? []) + [URLQueryItem(name: "r", value: request)]
        return link.url!
    }

    private func wait(_ phase: PlayWait.Phase, _ id: String, _ request: String, paths: TanninPaths, since: Date) -> PlayWait.Step {
        PlayWait.step(phase, id: id, request: request, state: RunningGames.read(paths: paths), isLive: { _ in true },
                      waited: Date().timeIntervalSince(since), startTimeout: 600, since: since)
    }

    @MainActor
    func testAFastSteamFailureEndsTheWaitOfItsRequest() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.reloadLibrary()
        let since = Date()
        model.handle(link(.steam(appid: 620), "testrequest", paths: home.paths))
        XCTAssertEqual(model.startingGame, 620)
        for _ in 0..<50 where model.startingGame != nil { try await Task.sleep(for: .milliseconds(100)) }
        XCTAssertNil(model.startingGame, "the start failed")
        XCTAssertEqual(wait(.starting, "steam:620", "testrequest", paths: home.paths, since: since), .failed(1),
                       "the request's wait ends with the failure, not at the start timeout")
    }

    @MainActor
    func testTwoRequestsForOneProgramAreFollowedUntilEachEnds() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let counted = #"n=$(cat "$1.count" 2>/dev/null || echo 0); n=$((n + 1)); echo $n > "$1.count"; [ $n = 1 ] && exec /bin/sleep 8; exit 3"#
        try home.installWineStandIn(in: home.engine, programCase: "*game.exe) \(counted) ;;")
        let exe = home.bottle.driveC.appending(path: "Games/testgame/game.exe")
        try FileManager.default.createDirectory(at: exe.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: exe)
        var bottle = try Bottle.load(home.bottle.url)
        let pin = Pin(name: "testgame", path: "Games/testgame/game.exe")
        bottle.settings.pins.append(pin)
        try bottle.save()
        let model = home.model()
        model.reloadBottles()
        let target = PlayLink.Target.pin(bottle: AppModel.steamBottleName, id: pin.id)
        let since = Date()
        model.handle(link(target, "first", paths: home.paths))
        try await Task.sleep(for: .milliseconds(400))
        model.handle(link(target, "second", paths: home.paths))
        for _ in 0..<150 where wait(.running, target.libraryID, "second", paths: home.paths, since: since) != .failed(3) {
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertEqual(wait(.running, target.libraryID, "second", paths: home.paths, since: since), .failed(3), "the second start failed")
        XCTAssertEqual(wait(.running, target.libraryID, "first", paths: home.paths, since: since), .keepWaiting(.running),
                       "the first request still runs after the second ended")
        XCTAssertEqual(RunningGames.read(paths: home.paths)?.games, [target.libraryID])
        for _ in 0..<200 where wait(.running, target.libraryID, "first", paths: home.paths, since: since) != .ended {
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertEqual(wait(.running, target.libraryID, "first", paths: home.paths, since: since), .ended)
        XCTAssertEqual(RunningGames.read(paths: home.paths)?.games, [])
    }
}
