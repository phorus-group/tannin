import XCTest
@testable import TanninKit

/// Starting a library game from the command line (highball#432): `tannin play` takes the ids
/// `tannin library` lists and library.json keys everything by, hands them to the app as the
/// play link a game's Mac app opens, and with --wait follows the app's running games.
final class PlayFromCommandLineTests: XCTestCase {
    func testEveryLibraryIdNamesTheTargetItsLinkStarts() {
        let uuid = UUID(uuidString: "B43215E4-3490-4E8A-835B-3668A02B279F")!
        let targets: [PlayLink.Target] = [.steam(appid: 2420510), .epic(appName: "Fortnite"), .gog(id: "1207658924"),
                                          .pin(bottle: "Games", id: uuid), .battlenet(product: "wow_classic"),
                                          .launcher(id: "ea-app")]
        for target in targets {
            XCTAssertEqual(PlayLink.Target(libraryID: target.libraryID), target, target.libraryID)
        }
        XCTAssertEqual(PlayLink.Target(libraryID: "steam:620")?.libraryID, "steam:620")
        // A Battle.net game's link is the one its Mac app would open (highball#417, #432).
        let link = PlayLink.url(for: .battlenet(product: "pro"), token: "t")
        XCTAssertEqual(link.absoluteString, "tannin://play/battlenet/pro?t=t")
        XCTAssertEqual(PlayLink.parse(link)?.target, .battlenet(product: "pro"))
    }

    /// An environment's name may hold a colon or a space; the program's id ends at its uuid.
    func testAProgramIdKeepsItsEnvironmentsWholeName() {
        let uuid = UUID(uuidString: "B43215E4-3490-4E8A-835B-3668A02B279F")!
        XCTAssertEqual(PlayLink.Target(libraryID: "pin:Old games: 1998:\(uuid.uuidString)"), .pin(bottle: "Old games: 1998", id: uuid))
        // A lowercase uuid typed by hand names the same program.
        XCTAssertEqual(PlayLink.Target(libraryID: "pin:Games:\(uuid.uuidString.lowercased())")?.libraryID, "pin:Games:\(uuid.uuidString)")
        // And its link is the one the Mac app for it would open.
        let url = PlayLink.url(for: .pin(bottle: "Old games", id: uuid), token: "t")
        XCTAssertEqual(PlayLink.parse(url)?.target, .pin(bottle: "Old games", id: uuid))
    }

    func testAnythingElseIsNotAnId() {
        for bad in ["", "steam", "steam:", "steam:0", "steam:-3", "steam:abc", "epic:", "pin:Games",
                    "pin::B43215E4-3490-4E8A-835B-3668A02B279F", "pin:Games:not-a-uuid", "gog:", "gog:abc",
                    "launcher:Steam Client", "launcher:../x", "2420510", "battlenet:", "battlenet:../wow", "battlenet:wow classic"] {
            XCTAssertNil(PlayLink.Target(libraryID: bad), bad)
        }
    }

    func testTheListingLeadsWithTheIdAndStaysOneLinePerGame() {
        let mac = TanninKit.LibraryItem(source: .steam, id: "steam:400", title: "Portal", bottleName: "Games",
                                          installed: false, installedOnMac: true, steamAppID: 400)
        XCTAssertEqual(LibraryListing.line(LibraryListing.entry(mac, title: "Portal")), "steam:400\tPortal\tGames\tinstalled on Mac")
        let epic = TanninKit.LibraryItem(source: .epic, id: "epic:Duck", title: "Cardpocalypse", bottleName: nil,
                                           installed: false, epicAppName: "Duck")
        XCTAssertEqual(LibraryListing.line(LibraryListing.entry(epic, title: "Card\tpocalypse\n")), "epic:Duck\tCard pocalypse \t-\tnot installed")
        let game = TanninKit.LibraryItem(source: .steam, id: "steam:620", title: "Portal 2", bottleName: "Games", installed: true)
        XCTAssertEqual(LibraryListing.line(LibraryListing.entry(game, title: "Portal Deux")), "steam:620\tPortal Deux\tGames\tinstalled")
    }

    /// The JSON names the Windows install for what it is and says what the player hid (highball#432).
    func testTheJSONSaysWhereAGameIsInstalledAndWhetherItIsHidden() throws {
        let pin = TanninKit.LibraryItem(source: .pin, id: "pin:EA:FBB214D7-6752-4D99-AADE-4913311A953D", title: "regedit", bottleName: "EA", installed: true)
        let entry = LibraryListing.entry(pin, title: "regedit (EA)", hidden: true)
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: JSONEncoder().encode(entry)) as? [String: Any])
        XCTAssertEqual(json["installedOnWindows"] as? Bool, true)
        XCTAssertEqual(json["installedOnMac"] as? Bool, false)
        XCTAssertEqual(json["hidden"] as? Bool, true)
        XCTAssertNil(json["installed"], "renamed before the command ships")
        XCTAssertEqual(LibraryListing.entry(pin, title: "regedit").hidden, false)
    }

    func testRunningGamesRoundTripAndAGoneAppReadsAsNothingKnown() throws {
        let home = FileManager.default.temporaryDirectory.appending(path: "hb-running-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: home) }
        let paths = TanninPaths(home: home)
        XCTAssertNil(RunningGames.current(paths: paths), "no file, no app")
        RunningGames.write(["steam:620", "epic:Duck"], paths: paths)
        XCTAssertEqual(RunningGames.read(paths: paths)?.pid, getpid())
        XCTAssertEqual(RunningGames.current(paths: paths, isLive: { _ in true }), ["steam:620", "epic:Duck"])
        XCTAssertNil(RunningGames.current(paths: paths, isLive: { _ in false }))
        // The writer here is this test process, which is alive and is the program it wrote down.
        XCTAssertEqual(RunningGames.current(paths: paths), ["steam:620", "epic:Duck"])
        RunningGames.write([], paths: paths)
        XCTAssertEqual(RunningGames.current(paths: paths), [])
    }

    func testOnlyALiveProcessRunningTheSameProgramCounts() throws {
        let me = Bundle.main.executableURL!.resolvingSymlinksInPath().path
        XCTAssertTrue(RunningGames.isLive(RunningGames(pid: getpid(), executable: me, games: [])))
        XCTAssertFalse(RunningGames.isLive(RunningGames(pid: getpid(), executable: "/Applications/Other.app/Contents/MacOS/Other", games: [])),
                       "a process id reused by another program")
        XCTAssertFalse(RunningGames.isLive(RunningGames(pid: 0, executable: me, games: [])))
        let gone = Process(); gone.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        try gone.run(); gone.waitUntilExit()
        XCTAssertFalse(RunningGames.isLive(RunningGames(pid: gone.processIdentifier, executable: "/usr/bin/true", games: [])))
    }

    func testTheWaitFollowsTheGameFromStartToQuit() {
        let id = "steam:620"
        // Not listed yet: keep waiting for the start, until the start timeout.
        XCTAssertEqual(PlayWait.step(.starting, id: id, running: nil, waited: 5, startTimeout: 600), .keepWaiting(.starting))
        XCTAssertEqual(PlayWait.step(.starting, id: id, running: ["steam:730"], waited: 5, startTimeout: 600), .keepWaiting(.starting))
        XCTAssertEqual(PlayWait.step(.starting, id: id, running: [], waited: 600, startTimeout: 600), .neverStarted)
        // Listed: running, whatever the time.
        XCTAssertEqual(PlayWait.step(.starting, id: id, running: [id], waited: 900, startTimeout: 600), .keepWaiting(.running))
        XCTAssertEqual(PlayWait.step(.running, id: id, running: [id, "steam:730"], waited: 7200, startTimeout: 600), .keepWaiting(.running))
        // Gone from the list, or the app quit: the game has ended.
        XCTAssertEqual(PlayWait.step(.running, id: id, running: ["steam:730"], waited: 7200, startTimeout: 600), .ended)
        XCTAssertEqual(PlayWait.step(.running, id: id, running: nil, waited: 7200, startTimeout: 600), .ended)
    }
}

final class PlayWaitOutcomeTests: XCTestCase {
    func testTheWaitEndsWithTheOutcomeTheAppRecordedForThisStart() {
        let since = Date(timeIntervalSince1970: 1000)
        let failed = RunningGames.Outcome(at: since.addingTimeInterval(1), status: 1)
        let fine = RunningGames.Outcome(at: since.addingTimeInterval(1), status: 0)
        let old = RunningGames.Outcome(at: since.addingTimeInterval(-60), status: 1)
        XCTAssertEqual(PlayWait.step(.starting, id: "pin:b:x", running: [], waited: 2, startTimeout: 600, outcome: failed, since: since), .failed(1))
        XCTAssertEqual(PlayWait.step(.starting, id: "pin:b:x", running: [], waited: 2, startTimeout: 600, outcome: fine, since: since), .ended)
        XCTAssertEqual(PlayWait.step(.starting, id: "pin:b:x", running: [], waited: 2, startTimeout: 600, outcome: old, since: since), .keepWaiting(.starting))
    }
}

final class PlayableIDTests: XCTestCase {
    func testTheAppPlaysSteamGamesOfItsSteamBottleOnly() {
        func steam(_ bottle: String?, installed: Bool, mac: Bool = false) -> TanninKit.LibraryItem {
            TanninKit.LibraryItem(source: .steam, id: "steam:620", title: "testgame", bottleName: bottle, installed: installed, installedOnMac: mac, steamAppID: 620)
        }
        XCTAssertTrue(LibraryIndex.appPlays(steam("Steam", installed: true)))
        XCTAssertFalse(LibraryIndex.appPlays(steam("Games", installed: true)))
        XCTAssertFalse(LibraryIndex.appPlays(steam(nil, installed: false, mac: true)))
        XCTAssertTrue(LibraryIndex.appPlays(TanninKit.LibraryItem(source: .gog, id: "gog:1", title: "testgame", bottleName: "Games", installed: true, gogID: "1")))
    }
}

final class PlayWaitRequestTests: XCTestCase {
    func testTheOutcomeOfThisRequestEndsTheWaitWhateverItsTime() {
        let since = Date(timeIntervalSince1970: 1000)
        let early = RunningGames.Outcome(at: since.addingTimeInterval(-1), status: 3, request: "testrequest")
        XCTAssertEqual(PlayWait.step(.starting, id: "pin:b:x", running: [], waited: 2, startTimeout: 600, outcome: early, since: since,
                                     request: "testrequest"), .failed(3))
        let other = RunningGames.Outcome(at: since.addingTimeInterval(5), status: 3, request: "otherrequest")
        XCTAssertEqual(PlayWait.step(.starting, id: "pin:b:x", running: [], waited: 2, startTimeout: 600, outcome: other, since: since,
                                     request: "testrequest"), .keepWaiting(.starting))
    }
}

final class HandoverWaitTests: XCTestCase {
    func testTheWaitLastsWhileAProgramFromTheGamesFolderRuns() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/handover-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let driveC = root.appending(path: "drive_c")
        let exe = driveC.appending(path: "Games/TestGame/launcher.exe")
        try FileManager.default.createDirectory(at: exe.deletingLastPathComponent(), withIntermediateDirectories: true)
        let markers = LibraryLaunch.markers(forFolderOf: exe, driveC: driveC)
        XCTAssertTrue(markers.contains("C:\\Games\\TestGame\\"))
        let child = Process()
        child.executableURL = URL(fileURLWithPath: "/bin/sh")
        child.arguments = ["-c", "sleep 1; true", "C:\\Games\\TestGame\\game.exe"]
        child.environment = ["WINEPREFIX": root.path]
        child.currentDirectoryURL = driveC
        try child.run()
        let started = Date()
        await LibraryLaunch.waitWhileRunning(markers: markers, prefix: root, poll: .milliseconds(100), tries: 3)
        XCTAssertGreaterThan(Date().timeIntervalSince(started), 0.8, "the wait ended while the handed-over program ran")
        if child.isRunning { child.terminate() }
    }
}

final class SteamBottleCopyTests: XCTestCase {
    func testASteamGameReadyInTheSteamBottleCountsWhateverRowTheLibraryShows() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "steam-copy-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let paths = TanninPaths(home: root)
        func bottle(_ name: String, installed: Bool) throws -> Bottle {
            let b = Bottle(url: paths.bottle(name), settings: BottleSettings(name: name, engineID: "testengine"))
            let steam = b.driveC.appending(path: "Program Files (x86)/Steam")
            try FileManager.default.createDirectory(at: steam.appending(path: "steamapps/common/testgame"), withIntermediateDirectories: true)
            try Data().write(to: steam.appending(path: "steam.exe"))
            if installed {
                try "\"AppState\"\n{\n\t\"appid\"\t\t\"620\"\n\t\"name\"\t\t\"testgame\"\n\t\"StateFlags\"\t\t\"4\"\n\t\"installdir\"\t\t\"testgame\"\n}\n"
                    .write(to: steam.appending(path: "steamapps/appmanifest_620.acf"), atomically: true, encoding: .utf8)
            }
            try b.save()
            return b
        }
        let steam = try bottle("Steam", installed: true)
        let games = try bottle("Games", installed: true)
        XCTAssertTrue(LibraryIndex.appPlaysSteam(appid: 620, bottles: [games, steam]))
        XCTAssertFalse(LibraryIndex.appPlaysSteam(appid: 620, bottles: [games]))
    }
}

final class StoreLaunchExitStatusTests: XCTestCase {
    func testEpicAndGOGLaunchesExitWithTheGamesStatus() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let cli = Bundle(for: Self.self).bundleURL.deletingLastPathComponent().appending(path: "tannin")
        try XCTSkipUnless(FileManager.default.isExecutableFile(atPath: cli.path), "tannin is not built beside the tests")
        let script = Process()
        script.executableURL = URL(fileURLWithPath: "/bin/bash")
        script.arguments = [app.appending(path: "Scripts/test-store-exit.sh").path, cli.path]
        let out = Pipe()
        script.standardOutput = out
        script.standardError = out
        try script.run()
        let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        script.waitUntilExit()
        XCTAssertEqual(script.terminationStatus, 0, text)
    }
}
