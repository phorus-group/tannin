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
        await home.model().startHousekeeping().value
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: home.paths.logs.path).count, 50)
    }
}
