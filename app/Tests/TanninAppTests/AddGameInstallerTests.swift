import XCTest
@testable import TanninKit
@testable import TanninApp

final class AddGameInstallerTests: XCTestCase {
    @MainActor
    func testAnInstallerThatFailsAddsNothingAndOneThatHandsOverAddsItsProgram() async throws {
        let home = try TestSteamHome()
        defer { home.tearDown() }
        let program = #"$WINEPREFIX/drive_c/Program Files/TestGame"#
        let installer = #"[ -f "$1.fail" ] && exit 3; ( sleep 3; mkdir -p "\#(program)"; : > "\#(program)/testgame.exe"; sleep 1 ) >/dev/null 2>&1 & exit 0"#
        try home.installWineStandIn(in: home.engine, programCase: "*setup.exe) \(installer) ;;")
        let setup = home.bottle.driveC.appending(path: "Downloads/setup.exe")
        try FileManager.default.createDirectory(at: setup.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: setup)
        let model = home.model()
        let bottle = try XCTUnwrap(model.bottles.first { $0.name == AppModel.steamBottleName })

        try Data().write(to: URL(fileURLWithPath: setup.path + ".fail"))
        await model.addProgram(setup, to: bottle)?.value
        XCTAssertEqual(model.alert?.title, T("bottle.run.failed", "setup.exe"))
        XCTAssertEqual(model.alert?.message, T("bottle.run.exitCode", 3))
        XCTAssertTrue(model.programs.isEmpty, "a failed installer adds nothing to the library")
        XCTAssertNil(model.programChoice)

        model.alert = nil
        try FileManager.default.removeItem(atPath: setup.path + ".fail")
        await model.addProgram(setup, to: bottle)?.value
        XCTAssertNil(model.alert)
        XCTAssertEqual(model.programs.map(\.name), ["testgame"], "the program the installer left after it handed over is in the library")
        XCTAssertEqual(try Bottle.load(home.bottle.url).settings.pins.map(\.path).filter { $0.hasSuffix("testgame.exe") },
                       ["Program Files/TestGame/testgame.exe"])
    }
}
