import XCTest
@testable import TanninKit

final class EpicInstallRefusalTests: XCTestCase {
    func testAnInstallLegendaryRefusesForItsLockFailsAlthoughItExitsWithZero() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "epic-lock-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = TanninPaths(home: root)
        let legendary = root.appending(path: "tools/legendary")
        try FileManager.default.createDirectory(at: legendary.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "#!/bin/sh\necho '[cli] ERROR: Failed to acquire installed data lock, only one instance of Legendary may install/import/move applications at a time.'\nexit 0\n"
            .write(to: legendary, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: legendary.path)
        let bottle = Bottle(url: paths.bottle("testbottle"), settings: BottleSettings(name: "testbottle", engineID: "testengine"))
        XCTAssertThrowsError(try EpicStore(paths: paths).installChecked("testgame", into: bottle)) { error in
            XCTAssertTrue("\(error)".contains("another Epic install"), "\(error)")
        }
    }
}
