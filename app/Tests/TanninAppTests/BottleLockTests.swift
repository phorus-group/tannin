import os
import XCTest
@testable import TanninKit
@testable import TanninApp

final class BottleLockTests: XCTestCase {
    func testTwoThreadsOfTheAppTakeTheBottleLockInTurn() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/bottle-lock-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let times = OSAllocatedUnfairLock(initialState: [String: Date]())
        let first = Thread {
            try? Bottle.withLock(folder) {
                Thread.sleep(forTimeInterval: 0.5)
                times.withLock { $0["firstEnd"] = Date() }
            }
        }
        let second = Thread {
            try? Bottle.withLock(folder) { times.withLock { $0["secondStart"] = Date() } }
        }
        first.start()
        Thread.sleep(forTimeInterval: 0.1)
        second.start()
        for _ in 0..<30 where times.withLock({ $0.count }) < 2 { Thread.sleep(forTimeInterval: 0.1) }
        let recorded = times.withLock { $0 }
        let end = try XCTUnwrap(recorded["firstEnd"]), start = try XCTUnwrap(recorded["secondStart"])
        XCTAssertGreaterThanOrEqual(start, end, "the second thread waited for the first")
    }

    @MainActor
    func testACommandLineWriterAndLaunchDuringAnEngineMoveWaitAndKeepTheNewEngine() async throws {
        let cli = Bundle(for: Self.self).bundleURL.deletingLastPathComponent().appending(path: "tannin")
        try XCTSkipUnless(FileManager.default.isExecutableFile(atPath: cli.path), "tannin is not built beside the tests")
        let home = try TestSteamHome(engineID: "x64-r27")
        defer { home.tearDown() }
        let old = try home.installEngine("x64-r27")
        try home.installEngine("x64-r28")
        let started = home.root.appending(path: "game-started")
        try home.installWineStandIn(in: old, programCase: #"*game.exe) : > "\#(started.path)" ;;"#)
        let exe = home.bottle.driveC.appending(path: "Games/testgame/game.exe")
        try FileManager.default.createDirectory(at: exe.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: exe)

        let bottle = try Bottle.load(home.bottle.url)
        let paths = home.paths
        let calls = OSAllocatedUnfairLock(initialState: 0)
        let move = Task.detached {
            try EngineUpgrade.move(bottle, to: "x64-r28", paths: paths, inUse: { _ in
                if calls.withLock({ $0 += 1; return $0 }) == 1 { Thread.sleep(forTimeInterval: 3) }
                return false
            })
        }
        try await Task.sleep(for: .milliseconds(500))
        func command(_ arguments: [String]) throws -> Process {
            let process = Process()
            process.executableURL = cli
            process.arguments = arguments
            process.environment = ["TANNIN_HOME": paths.home.path, "PATH": "/usr/bin:/bin"]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
            return process
        }
        let writer = try command(["bottle", "set", AppModel.steamBottleName, "dlloverrides", "testvalue"])
        let launch = try command(["run", AppModel.steamBottleName, exe.path])
        try await Task.sleep(for: .milliseconds(1000))
        XCTAssertFalse(FileManager.default.fileExists(atPath: started.path), "the launch waited for the move")
        _ = try await move.value
        for process in [writer, launch] {
            for _ in 0..<200 where process.isRunning { try await Task.sleep(for: .milliseconds(100)) }
        }
        let saved = try Bottle.load(home.bottle.url).settings
        XCTAssertEqual(saved.engineID, "x64-r28", "the writer that read before the move kept the new engine")
        XCTAssertEqual(saved.dllOverrides, "testvalue")
        XCTAssertNotEqual(launch.terminationStatus, 0, "the launch on the engine the bottle left stops")
        XCTAssertFalse(FileManager.default.fileExists(atPath: started.path))
    }
}
