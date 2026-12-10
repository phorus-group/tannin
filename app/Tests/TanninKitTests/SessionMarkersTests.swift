import XCTest
@testable import TanninKit

final class SessionMarkersTests: XCTestCase {
    func testExecutableMarkerIsTheFileName() {
        let m = SessionWatch.markers(executable: URL(fileURLWithPath: "/b/drive_c/Games/Warframe/Tools/Launcher.exe"))
        XCTAssertEqual(m, ["Launcher.exe"])
        let ps = #"  123 ?? 0:01.00 C:\Games\Warframe\Tools\Launcher.exe -cluster:public"#
        XCTAssertTrue(SessionWatch.isAlive(markers: m, ps: ps))
        XCTAssertFalse(SessionWatch.isAlive(markers: m, ps: "  9 ?? 0:00.10 C:\\windows\\system32\\services.exe"))
    }
}

final class LastSessionTests: XCTestCase {
    func testTheCommandLineReportFindsTheLastSessionOfAGameByTitleAndBottle() throws {
        let logs = FileManager.default.temporaryDirectory.appending(path: "sessions-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: logs) }
        let start = Date(timeIntervalSince1970: 1_000_000)
        SessionWatch.append(SessionRecord(title: "testgame", bottle: "Steam", appid: 620, started: start, ended: start.addingTimeInterval(600),
                                          reason: "ended", renderer: "dxmt", engine: "x64-r24"), to: logs)
        SessionWatch.append(SessionRecord(title: "other", bottle: "Steam", appid: 10, started: start, ended: start.addingTimeInterval(60),
                                          reason: "ended"), to: logs)
        let last = try XCTUnwrap(SessionWatch.last(title: "TESTGAME", bottle: "Steam", in: logs))
        XCTAssertEqual(last.seconds, 600)
        XCTAssertEqual(last.engine, "x64-r24")
        XCTAssertNil(SessionWatch.last(title: "testgame", bottle: "Games", in: logs))
    }
}
