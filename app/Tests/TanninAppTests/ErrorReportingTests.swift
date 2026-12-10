import XCTest
@testable import TanninKit
@testable import TanninApp

final class ErrorReportingTests: XCTestCase {
    @MainActor
    func testNewBottleSaysWhyABottleWasNotCreated() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        let problem = await model.createBottleProblem(name: AppModel.steamBottleName, windows: .win10)
        XCTAssertEqual(problem, "Bottle 'Steam' already exists")
    }

    @MainActor
    func testRunSaysWhyAProgramDidNotStart() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        let file = home.bottle.driveC.appending(path: "setup.exe")
        try Data().write(to: file)
        await model.run(file, in: home.bottle)?.value
        XCTAssertEqual(model.alert?.title, T("bottle.run.failed", "setup.exe"))
        XCTAssertFalse(model.alert?.message.isEmpty ?? true)
    }

    @MainActor
    func testDeleteBottleSaysWhyABottleWasNotDeleted() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        let ghost = Bottle(url: home.paths.bottle("testbottle"), settings: BottleSettings(name: "testbottle", engineID: "testengine"))
        model.deleteBottle(ghost)
        XCTAssertEqual(model.alert?.title, T("bottle.delete.failed"))
    }
}
