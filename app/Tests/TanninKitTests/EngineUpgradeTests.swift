import XCTest
@testable import TanninKit

final class EngineUpgradeTests: XCTestCase {
    func testEnginesCompareByTheirRevisionNumber() {
        XCTAssertTrue(EngineUpgrade.isNewer("x64-r13", than: "x64-r9"))
        XCTAssertTrue(EngineUpgrade.isNewer("x64-r23", than: "x64-r13"))
        XCTAssertFalse(EngineUpgrade.isNewer("x64-r9", than: "x64-r23"))
        XCTAssertFalse(EngineUpgrade.isNewer("x64-r23", than: "x64-r23"))
        XCTAssertFalse(EngineUpgrade.isNewer("x64-r23", than: "arm64-wine11.18-r6"))
        XCTAssertTrue(EngineUpgrade.isNewer("x64-2026.12.10", than: "x64-2026.12.9"), "a release engine is named by its CalVer tag")
        XCTAssertTrue(EngineUpgrade.isNewer("x64-2026.12.1", than: "x64-r23"), "a release engine follows the numbered builds before the first release")
        XCTAssertFalse(EngineUpgrade.isNewer("x64-r23", than: "x64-2026.12.1"))
        XCTAssertFalse(EngineUpgrade.isNewer("x64-2026.12.1", than: "arm64-wine11.18-r6"))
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

    func testAMoveTakesTheNewGraphicsModeUnlessThePersonChoseOne() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "engine-upgrade-mode-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = TanninPaths(home: root)
        for explicit in [false, true] {
            var settings = BottleSettings(name: "testbottle\(explicit)", engineID: "arm64-2026.12.1")
            settings.renderer = .dxvk
            settings.rendererExplicit = explicit
            let bottle = Bottle(url: paths.bottle(settings.name), settings: settings)
            try FileManager.default.createDirectory(at: bottle.url, withIntermediateDirectories: true)
            try bottle.save()
            let moved = try EngineUpgrade.move(bottle, to: "arm64-2026.12.2", paths: paths, renderer: .dxmt)
            XCTAssertEqual(moved.settings.renderer, explicit ? .dxvk : .dxmt)
        }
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

    private func failingMove(_ root: URL, before: (Bottle) throws -> Void) throws {
        let paths = TanninPaths(home: root)
        let bottle = Bottle(url: paths.bottle("testbottle"), settings: BottleSettings(name: "testbottle", engineID: "x64-r13"))
        let save = bottle.driveC.appending(path: "users/testuser/AppData/Roaming/testgame/save.dat")
        try FileManager.default.createDirectory(at: save.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("testdata".utf8).write(to: save)
        try bottle.save()
        let date = Date(timeIntervalSince1970: 1_796_860_800)
        let folder = EngineUpgrade.backupFolder(paths: paths, engineID: "x64-r23", date: date)
        let older = folder.appending(path: "testbottle/older.txt")
        try FileManager.default.createDirectory(at: older.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("testdata".utf8).write(to: older)
        try before(bottle)
        for _ in 0..<3 {
            XCTAssertThrowsError(try EngineUpgrade.move(bottle, to: "x64-r23", paths: paths, date: date)) { error in
                XCTAssertTrue(error is EngineUpgrade.CopyFailed, "\(error)")
                XCTAssertFalse((error as? EngineUpgrade.CopyFailed)?.reason.isEmpty ?? true)
            }
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path), ["testbottle"], "only the older backup is left")
        }
        XCTAssertEqual(try String(contentsOf: older, encoding: .utf8), "testdata")
        XCTAssertEqual(try String(contentsOf: save, encoding: .utf8), "testdata")
        XCTAssertEqual(try Bottle.load(bottle.url).settings.engineID, "x64-r13")
    }

    func testACopyThatFailsLeavesNoPartBehindAndKeepsTheOlderBackup() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "engine-upgrade-\(UUID().uuidString)")
        var locked = ""
        defer { chmod(locked, 0o644); try? FileManager.default.removeItem(at: root) }
        try failingMove(root) { bottle in
            let file = bottle.driveC.appending(path: "users/testuser/AppData/Roaming/testgame/zz-locked.dat")
            try Data("testdata".utf8).write(to: file)
            locked = file.path
            chmod(locked, 0)
        }
    }

    func testAMoveOnAFullDiskLeavesNoPartBehindAndKeepsTheOlderBackup() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "engine-upgrade-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let disk = root.appending(path: "disk"), image = root.appending(path: "disk.dmg")
        try Shell.run("/usr/bin/hdiutil", ["create", "-size", "8m", "-fs", "HFS+", "-volname", "testdisk", image.path])
        try Shell.run("/usr/bin/hdiutil", ["attach", "-nobrowse", "-mountpoint", disk.path, image.path])
        defer { try? Shell.run("/usr/bin/hdiutil", ["detach", "-force", disk.path]) }
        try failingMove(disk) { bottle in
            let folder = bottle.driveC.appending(path: "users/testuser/AppData/Roaming/testgame")
            try Data(count: 3_000_000).write(to: folder.appending(path: "yy-large.dat"))
            let values = try disk.resourceValues(forKeys: [.volumeAvailableCapacityKey])
            let free = values.volumeAvailableCapacity ?? 0
            if free > 2_000_000 { try Data(count: free - 1_500_000).write(to: disk.appending(path: "filler.dat")) }
        }
    }
}

final class EngineBlockedTests: XCTestCase {
    func testAnEngineFileWithTheQuarantineAttributeIsBlocked() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "engine-blocked-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let manifest = EngineManifest(id: "x64-r23", displayName: "x64-r23", arch: "x86_64", minMacOS: "14.0", components: [:])
        let engine = InstalledEngine(manifest: manifest, root: root)
        for file in InstalledEngine.requiredFiles(for: manifest) {
            let url = root.appending(path: file)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        XCTAssertNil(EngineUpgrade.blockedFile(in: engine))
        let library = root.appending(path: "engine/lib/wine/x86_64-unix/winemetal.so")
        try Data().write(to: library)
        let value = Data("0081;00000000;Safari;".utf8)
        XCTAssertEqual(value.withUnsafeBytes { setxattr(library.path, "com.apple.quarantine", $0.baseAddress, value.count, 0, 0) }, 0)
        XCTAssertEqual(EngineUpgrade.blockedFile(in: engine)?.lastPathComponent, "winemetal.so")
    }
}

final class EngineMoveSafetyTests: XCTestCase {
    private func home() throws -> (URL, TanninPaths, Bottle) {
        let root = FileManager.default.temporaryDirectory.appending(path: "engine-move-\(UUID().uuidString)")
        let paths = TanninPaths(home: root)
        let bottle = Bottle(url: paths.bottle("testbottle"), settings: BottleSettings(name: "testbottle", engineID: "x64-r13"))
        try FileManager.default.createDirectory(at: bottle.driveC, withIntermediateDirectories: true)
        try bottle.save()
        return (root, paths, bottle)
    }

    func testABottleWrittenBeforeTheChoiceWasRecordedCountsAsChosen() throws {
        let json = #"{"name":"testbottle","engineID":"x64-r13","pins":[],"recipes":[]}"#
        let settings = try JSONDecoder().decode(BottleSettings.self, from: Data(json.utf8))
        XCTAssertTrue(settings.engineExplicit)
        let bottle = Bottle(url: URL(fileURLWithPath: "/testhome/bottles/testbottle"), settings: settings)
        XCTAssertTrue(EngineUpgrade.movable([bottle], to: "x64-r23").isEmpty)
    }

    func testABottleInUseOrChosenSinceIsNotMoved() throws {
        let (root, paths, bottle) = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        XCTAssertThrowsError(try EngineUpgrade.move(bottle, to: "x64-r23", paths: paths, inUse: { _ in true }))
        XCTAssertEqual(try Bottle.load(bottle.url).settings.engineID, "x64-r13")
        var chosen = try Bottle.load(bottle.url)
        chosen.settings.engineExplicit = true
        try chosen.save()
        XCTAssertThrowsError(try EngineUpgrade.move(bottle, to: "x64-r23", paths: paths, inUse: { _ in false }))
        XCTAssertEqual(try Bottle.load(bottle.url).settings.engineID, "x64-r13")
        XCTAssertFalse(FileManager.default.fileExists(atPath: paths.home.appending(path: "tannin-backups").path))
    }
}

final class EngineMoveCommitTests: XCTestCase {
    private func home() throws -> (URL, TanninPaths, Bottle) {
        let root = FileManager.default.temporaryDirectory.appending(path: "engine-commit-\(UUID().uuidString)")
        let paths = TanninPaths(home: root)
        var settings = BottleSettings(name: "testbottle", engineID: "x64-r13")
        settings.engineExplicit = false
        let bottle = Bottle(url: paths.bottle("testbottle"), settings: settings)
        try FileManager.default.createDirectory(at: bottle.driveC, withIntermediateDirectories: true)
        try bottle.save()
        return (root, paths, bottle)
    }

    func testAPinWrittenDuringTheBackupStaysAfterTheMove() throws {
        let (root, paths, bottle) = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        var calls = 0
        let moved = try EngineUpgrade.move(bottle, to: "x64-r23", paths: paths, inUse: { b in
            calls += 1
            if calls == 2 {
                var changed = try! Bottle.load(b.url)
                changed.settings.pins.append(Pin(name: "testgame", path: "Games/testgame.exe"))
                try! changed.save()
            }
            return false
        })
        let saved = try Bottle.load(bottle.url)
        XCTAssertEqual(saved.settings.engineID, "x64-r23")
        XCTAssertEqual(saved.settings.pins.map(\.name), ["testgame"])
        XCTAssertEqual(moved.settings.pins.map(\.name), ["testgame"])
    }

    func testAnEngineChosenDuringTheBackupIsKept() throws {
        let (root, paths, bottle) = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        var calls = 0
        XCTAssertThrowsError(try EngineUpgrade.move(bottle, to: "x64-r23", paths: paths, inUse: { b in
            calls += 1
            if calls == 2 {
                var changed = try! Bottle.load(b.url)
                changed.settings.engineID = "x64-r20"
                changed.settings.engineExplicit = true
                try! changed.save()
            }
            return false
        }))
        XCTAssertEqual(try Bottle.load(bottle.url).settings.engineID, "x64-r20")
    }

    func testTheMoveHoldsTheBottleLockThatSettingsWritersTake() throws {
        let (root, paths, bottle) = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        var lockedDuringMove = false
        _ = try EngineUpgrade.move(bottle, to: "x64-r23", paths: paths, inUse: { b in
            lockedDuringMove = !Bottle.tryLock(b.url)
            return false
        })
        XCTAssertTrue(lockedDuringMove)
        XCTAssertTrue(Bottle.tryLock(bottle.url), "free again after the move")
    }
}
