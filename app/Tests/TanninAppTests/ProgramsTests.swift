import XCTest
@testable import TanninKit
@testable import TanninApp

final class ProgramsTests: XCTestCase {
    @MainActor
    private func homeWithProgram() throws -> (TestSteamHome, Bottle, Pin) {
        let home = try TestSteamHome()
        var settings = BottleSettings(name: "testbottle", engineID: home.engine.id)
        let exe = home.paths.bottle("testbottle").appending(path: "drive_c/Games/TestGame/TestGame.exe")
        try FileManager.default.createDirectory(at: exe.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: exe)
        let pin = Pin(name: "TestGame", path: "Games/TestGame/TestGame.exe")
        settings.pins = [pin]
        let bottle = Bottle(url: home.paths.bottle("testbottle"), settings: settings)
        try bottle.save()
        return (home, bottle, pin)
    }

    @MainActor
    func testAProgramAddedToABottleIsInTheLibrary() throws {
        let (home, _, pin) = try homeWithProgram()
        defer { home.tearDown() }
        let model = home.model()
        XCTAssertEqual(model.programs.map(\.id), ["pin:testbottle:\(pin.id.uuidString)"])
        XCTAssertEqual(model.programs.first?.name, "TestGame")
    }

    @MainActor
    func testAPlayLinkToAProgramStartsItInItsBottle() async throws {
        let (home, _, pin) = try homeWithProgram()
        defer { home.tearDown() }
        let model = home.model()
        let target = PlayLink.Target.pin(bottle: "testbottle", id: pin.id)
        XCTAssertEqual(model.linkAction(PlayLink.url(for: target, token: PlayLink.token(in: home.paths))), .launch(target))
        XCTAssertEqual(model.linkAction(PlayLink.url(for: target, token: "testtoken")), .showProgram(target.libraryID))
        await model.launch(target)?.value
        XCTAssertEqual(model.alert?.title, T("bottle.run.failed", "TestGame"))
        XCTAssertTrue(model.otherGamesRunning.isEmpty)
        let outcome = try XCTUnwrap(RunningGames.read(paths: home.paths)?.outcomes?[target.libraryID])
        XCTAssertNotEqual(outcome.status, 0, "tannin play --wait sees the failed start")
        var link = URLComponents(url: PlayLink.url(for: target, token: PlayLink.token(in: home.paths)), resolvingAgainstBaseURL: false)!
        link.queryItems = (link.queryItems ?? []) + [URLQueryItem(name: "r", value: "testrequest")]
        model.handle(link.url!)
        for _ in 0..<50 where RunningGames.read(paths: home.paths)?.outcomes?[target.libraryID]?.request == nil {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertEqual(RunningGames.read(paths: home.paths)?.outcomes?[target.libraryID]?.request, "testrequest")
    }

    @MainActor
    func testOpeningAWindowsProgramFromFinderOpensAddGameWithTheFile() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let model = home.model()
        model.openMainWindow = {}
        let file = URL(fileURLWithPath: "/testdir/setup.exe")
        model.openFiles([URL(fileURLWithPath: "/testdir/readme.txt"), file])
        XCTAssertTrue(model.addGameOpen)
        XCTAssertEqual(model.addGameTab, 1)
        XCTAssertEqual(model.pendingProgramFile, file)
    }
}

final class ProgramInstallFlowTests: XCTestCase {
    @MainActor
    func testAProgramChosenInAddGameIsPinnedAndAnInstallerAsksWhichProgramItAdded() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let bottle = Bottle(url: home.paths.bottle("testbottle"), settings: BottleSettings(name: "testbottle", engineID: home.engine.id))
        try FileManager.default.createDirectory(at: bottle.driveC, withIntermediateDirectories: true)
        try bottle.save()
        let game = bottle.driveC.appending(path: "Games/TestGame/TestGame.exe")
        try FileManager.default.createDirectory(at: game.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: game)
        let model = home.model()
        model.addProgram(game, to: bottle)
        XCTAssertEqual(model.programs.map(\.name), ["TestGame"])

        model.finishInstall(["Games/Other/Other.exe", "Games/Other/Editor.exe"], in: bottle)
        XCTAssertEqual(model.programChoice, ProgramChoice(bottle: "testbottle", files: ["Games/Other/Other.exe", "Games/Other/Editor.exe"]))
        let other = bottle.driveC.appending(path: "Games/Other/Other.exe")
        try FileManager.default.createDirectory(at: other.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: other)
        model.finishInstall(["Games/Other/Other.exe"], in: bottle)
        XCTAssertEqual(Set(model.programs.map(\.name)), ["TestGame", "Other"])
    }

    @MainActor
    func testAFailedInstallerAddsNothingAndAnInstallerWithoutANewProgramAsksForOne() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let bottle = Bottle(url: home.paths.bottle("testbottle"), settings: BottleSettings(name: "testbottle", engineID: home.engine.id))
        try FileManager.default.createDirectory(at: bottle.driveC, withIntermediateDirectories: true)
        try bottle.save()
        let setup = bottle.driveC.appending(path: "setup.exe")
        try Data().write(to: setup)
        let model = home.model()
        await model.addProgram(setup, to: bottle)?.value
        XCTAssertNil(model.programChoice)
        XCTAssertTrue(model.programs.isEmpty)
        XCTAssertEqual(model.alert?.title, T("bottle.run.failed", "setup.exe"))
        model.finishInstall([], in: bottle)
        XCTAssertEqual(model.programChoice, ProgramChoice(bottle: "testbottle", files: []))
    }

    @MainActor
    func testAPlayLinkThatArrivesBeforeTheLibraryIsReadStartsTheGameOnceItIs() throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        try home.install(appid: 620)
        let model = home.model()
        model.libraryLoaded = false
        model.handle(PlayLink.url(for: .steam(appid: 620), token: PlayLink.token(in: home.paths)))
        XCTAssertNil(model.startingGame)
        model.reloadLibrary()
        XCTAssertEqual(model.startingGame, 620)
    }
}
