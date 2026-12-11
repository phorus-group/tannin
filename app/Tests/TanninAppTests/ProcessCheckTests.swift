import XCTest
@testable import TanninKit
@testable import TanninApp

final class ProcessCheckTests: XCTestCase {
    @MainActor
    func testATickWhileTheLastOneStillRunsIsSkipped() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        async let first: Void = model.tick()
        async let second: Void = model.tick()
        _ = await (first, second)
        XCTAssertEqual(model.processChecks, 1)
        await model.tick()
        XCTAssertEqual(model.processChecks, 2)
    }
}
