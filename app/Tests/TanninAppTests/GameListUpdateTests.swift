import XCTest
@testable import TanninKit
@testable import TanninApp

final class GameListUpdateTests: XCTestCase {
    @MainActor
    func testAPollTickUpdatesTheCompatibilityListWhenTheLastUpdateIsADayOld() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let suite = "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-test-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Date().addingTimeInterval(-2 * 86_400), forKey: AppSettings.gameListCheckedKey)
        let model = home.model()
        model.settingsDefaults = defaults
        model.updatesGameList = true
        let calls = Counter()
        model.gameListUpdater = { _ in calls.add() }
        await model.tick()
        for _ in 0..<50 where calls.value == 0 { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(calls.value, 1)
    }
}

final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    var value: Int { lock.withLock { count } }
    func add() { lock.withLock { count += 1 } }
}
