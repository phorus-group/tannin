import XCTest
@testable import TanninKit
@testable import TanninApp

final class LogPruningTests: XCTestCase {
    @MainActor
    func testTheAppDeletesOldLogsBeyondTheNewestFifty() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try FileManager.default.createDirectory(at: home.paths.logs, withIntermediateDirectories: true)
        let old = Date().addingTimeInterval(-30 * 86_400)
        for i in 0..<55 {
            let file = home.paths.logs.appending(path: "old-\(i).log")
            try "testline\n".write(to: file, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.modificationDate: old.addingTimeInterval(Double(i))], ofItemAtPath: file.path)
        }
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-startup-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(false, forKey: AppSettings.updateGameListKey)
        defaults.set(false, forKey: AppSettings.startSteamKey)
        let model = AppModel(paths: home.paths, startup: .init(settings: defaults, standard: defaults, gameDirectories: { [] },
                                                               gameListUpdater: { _ in XCTFail("the game list was fetched") }))
        for _ in 0..<100 where (try? FileManager.default.contentsOfDirectory(atPath: home.paths.logs.path).count) != 50 {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: home.paths.logs.path).count, 50)
        withExtendedLifetime(model) {}
    }
}
