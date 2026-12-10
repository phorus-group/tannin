import XCTest
@testable import TanninKit

final class EngineUpgradeTests: XCTestCase {
    func testEnginesCompareByTheirRevisionNumber() {
        XCTAssertTrue(EngineUpgrade.isNewer("x64-r13", than: "x64-r9"))
        XCTAssertTrue(EngineUpgrade.isNewer("x64-r23", than: "x64-r13"))
        XCTAssertFalse(EngineUpgrade.isNewer("x64-r9", than: "x64-r23"))
        XCTAssertFalse(EngineUpgrade.isNewer("x64-r23", than: "x64-r23"))
        XCTAssertFalse(EngineUpgrade.isNewer("x64-r23", than: "arm64-wine11.18-r6"))
    }

    func testOnlyBottlesOnAnOlderEngineOfTheSameLineThatThePersonDidNotChooseMove() {
        func bottle(_ name: String, _ engine: String, explicit: Bool = false) -> Bottle {
            var settings = BottleSettings(name: name, engineID: engine)
            settings.engineExplicit = explicit
            return Bottle(url: URL(fileURLWithPath: "/testhome/bottles/\(name)"), settings: settings)
        }
        let bottles = [bottle("old", "x64-r9"), bottle("older", "x64-r13"), bottle("chosen", "x64-r13", explicit: true),
                       bottle("same", "x64-r23"), bottle("arm", "arm64-wine11.18-r6")]
        XCTAssertEqual(EngineUpgrade.movable(bottles, to: "x64-r23").map(\.settings.name), ["old", "older"])
    }

    func testAMoveBacksUpTheSavesTheSteamAccountsAndTheSettingsFirst() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "engine-upgrade-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = TanninPaths(home: root)
        let bottle = Bottle(url: paths.bottle("testbottle"), settings: BottleSettings(name: "testbottle", engineID: "x64-r13"))
        let save = bottle.driveC.appending(path: "users/testuser/AppData/Roaming/testgame/save.dat")
        let account = bottle.driveC.appending(path: "Program Files (x86)/Steam/userdata/1/config/localconfig.vdf")
        for file in [save, account] {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data("testdata".utf8).write(to: file)
        }
        try bottle.save()
        let date = Date(timeIntervalSince1970: 1_796_860_800)
        let moved = try EngineUpgrade.move(bottle, to: "x64-r23", paths: paths, date: date)
        XCTAssertEqual(moved.settings.engineID, "x64-r23")
        XCTAssertEqual(try Bottle.load(bottle.url).settings.engineID, "x64-r23")
        let backup = EngineUpgrade.backupFolder(paths: paths, engineID: "x64-r23", date: date).appending(path: "testbottle")
        XCTAssertEqual(backup.deletingLastPathComponent().lastPathComponent, "2026-12-10-before-engine-x64-r23")
        XCTAssertEqual(try String(contentsOf: backup.appending(path: "drive_c/users/testuser/AppData/Roaming/testgame/save.dat"), encoding: .utf8), "testdata")
        XCTAssertTrue(FileManager.default.fileExists(atPath: backup.appending(path: "drive_c/Program Files (x86)/Steam/userdata/1/config/localconfig.vdf").path))
        XCTAssertEqual(try Bottle.load(backup).settings.engineID, "x64-r13")
    }
}
