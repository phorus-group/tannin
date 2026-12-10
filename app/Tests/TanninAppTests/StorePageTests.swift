import XCTest
@testable import TanninKit
@testable import TanninApp

final class StorePageTests: XCTestCase {
    @MainActor
    func testOpenStorePageWithoutSteamOpensTheStoreInTheBrowser() {
        let model = AppModel(paths: TanninPaths(home: FileManager.default.temporaryDirectory.appending(path: "store-\(UUID().uuidString)")),
                             startServices: false)
        var opened: [URL] = []
        model.openInBrowser = { opened.append($0) }
        model.openStorePage(620)
        XCTAssertEqual(opened, [URL(string: "https://store.steampowered.com/app/620")!])
    }
}
