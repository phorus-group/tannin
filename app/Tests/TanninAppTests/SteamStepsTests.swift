import XCTest
@testable import TanninKit
@testable import TanninApp

final class SteamStepsTests: XCTestCase {
    func testTheSteamSetupShowsOnlyTheStepsTheRecipeHas() {
        XCTAssertEqual(SteamStep.allCases, [.bottle, .download, .install, .firstStart])
    }

    func testTheInstallStepStartsWhenTheInstallerRunsAndNotWhenItsDownloadStarts() {
        XCTAssertEqual(SteamStep.download.after("[steam] step 3/6 — SteamSetup"), .download)
        XCTAssertEqual(SteamStep.download.after("[steam] starting SteamSetup.exe"), .install)
        XCTAssertEqual(SteamStep.bottle.after("[steam] starting SteamSetup.exe"), .bottle)
    }
}
