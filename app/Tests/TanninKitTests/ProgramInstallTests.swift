import XCTest
@testable import TanninKit

final class ProgramInstallTests: XCTestCase {
    func testAnInstallerIsToldFromAProgramByItsName() {
        XCTAssertTrue(ProgramInstall.isInstaller(URL(fileURLWithPath: "/testdir/setup_testgame_1.0.exe")))
        XCTAssertTrue(ProgramInstall.isInstaller(URL(fileURLWithPath: "/testdir/testgame.msi")))
        XCTAssertTrue(ProgramInstall.isInstaller(URL(fileURLWithPath: "/testdir/TestGameInstaller.exe")))
        XCTAssertFalse(ProgramInstall.isInstaller(URL(fileURLWithPath: "/testdir/testgame.exe")))
    }

    func testTheProgramsAnInstallerAddedLeaveOutUninstallersAndTheWindowsFolder() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "program-install-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let driveC = root.appending(path: "drive_c")
        func make(_ path: String) throws {
            let url = driveC.appending(path: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        try make("windows/system32/notepad.exe")
        let before = ProgramInstall.programs(in: driveC)
        try make("Games/TestGame/TestGame.exe")
        try make("Games/TestGame/unins000.exe")
        try make("windows/system32/newtool.exe")
        XCTAssertEqual(ProgramInstall.added(before: before, after: ProgramInstall.programs(in: driveC)), ["Games/TestGame/TestGame.exe"])
    }

    func testAProgramIsPinnedInItsBottle() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "program-pin-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = TanninPaths(home: root)
        let bottle = Bottle(url: paths.bottle("testbottle"), settings: BottleSettings(name: "testbottle", engineID: "testengine"))
        try FileManager.default.createDirectory(at: bottle.driveC.appending(path: "Games/TestGame"), withIntermediateDirectories: true)
        let exe = bottle.driveC.appending(path: "Games/TestGame/TestGame.exe")
        try Data().write(to: exe)
        try bottle.save()
        try ProgramInstall.pin(exe, in: bottle, paths: paths)
        let pins = try Bottle.load(bottle.url).settings.pins
        XCTAssertEqual(pins.map(\.name), ["TestGame"])
        XCTAssertEqual(pins.first?.path, "Games/TestGame/TestGame.exe")
        try ProgramInstall.pin(exe, in: try Bottle.load(bottle.url), paths: paths)
        XCTAssertEqual(try Bottle.load(bottle.url).settings.pins.count, 1)
    }
}

final class InstallerHandoverTests: XCTestCase {
    func testTheScanWaitsForAProcessTheInstallerLeftRunning() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/installer-handover-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let driveC = root.appending(path: "drive_c")
        try FileManager.default.createDirectory(at: driveC, withIntermediateDirectories: true)
        let before = Set(ProcessTable.processes(ofPrefix: root))
        let child = Process()
        child.executableURL = URL(fileURLWithPath: "/bin/sh")
        child.arguments = ["-c", "sleep 1; true", "C:\\users\\testuser\\Temp\\setup-child.exe"]
        child.environment = ["WINEPREFIX": root.path]
        child.currentDirectoryURL = driveC
        try child.run()
        try await Task.sleep(for: .milliseconds(100))
        let started = Date()
        await ProgramInstall.waitForInstaller(prefix: root, before: before, poll: .milliseconds(100))
        XCTAssertGreaterThan(Date().timeIntervalSince(started), 0.7)
        if child.isRunning { child.terminate() }
    }
}
