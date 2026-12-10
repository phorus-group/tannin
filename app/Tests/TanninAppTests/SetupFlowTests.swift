import XCTest
@testable import TanninKit
@testable import TanninApp

final class SetupFlowTests: XCTestCase {
    @MainActor
    func testEngineDoneSkipsTheSteamOfferWhenSteamIsInstalled() {
        let paths = TanninPaths(home: FileManager.default.temporaryDirectory.appending(path: "setup-\(UUID().uuidString)"))
        let model = AppModel(paths: paths, startServices: false)
        model.bottles = [Bottle(url: paths.bottle("Steam"), settings: BottleSettings(name: "Steam", engineID: "x64-r13"))]
        model.continueAfterEngine()
        XCTAssertEqual(model.setupPage, .done)
    }

    @MainActor
    func testEngineDoneOffersSteamWhenItIsNotInstalled() {
        let model = AppModel(paths: TanninPaths(home: FileManager.default.temporaryDirectory.appending(path: "setup-\(UUID().uuidString)")), startServices: false)
        model.continueAfterEngine()
        XCTAssertEqual(model.setupPage, .steamOffer)
    }
}

final class LogTitleTests: XCTestCase {
    @MainActor
    func testGameLogIsTitledWithTheGameName() {
        let model = AppModel(paths: TanninPaths(home: FileManager.default.temporaryDirectory.appending(path: "log-\(UUID().uuidString)")), startServices: false)
        model.openLog("Steam", title: "testgame")
        XCTAssertEqual(model.logTitle, "testgame")
        model.openLog("Steam")
        XCTAssertEqual(model.logTitle, "Steam")
    }

    @MainActor
    func testShowLogWithoutALogShowsNoOtherText() {
        let model = AppModel(paths: TanninPaths(home: FileManager.default.temporaryDirectory.appending(path: "log-\(UUID().uuidString)")), startServices: false)
        model.logText = "testline"
        model.openLog("Steam", title: "testgame")
        XCTAssertEqual(model.logText, "")
    }
}
