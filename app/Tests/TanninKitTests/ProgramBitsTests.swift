import XCTest
@testable import TanninKit

final class ProgramBitsTests: XCTestCase {
    private let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Fixtures/pe")

    private func folder(_ files: [String: String]) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appending(path: "program-bits-\(UUID().uuidString)")
        for (path, fixture) in files {
            let target = dir.appending(path: path)
            try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: fixtures.appending(path: fixture), to: target)
        }
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        return dir
    }

    func testThePEHeaderSaysWhetherAProgramIs32Or64Bit() throws {
        XCTAssertEqual(PEBits.of(fixtures.appending(path: "game32.exe")), .bits32)
        XCTAssertEqual(PEBits.of(fixtures.appending(path: "game64.exe")), .bits64)
        XCTAssertNil(PEBits.of(fixtures.appending(path: "start.c")))
        XCTAssertNil(PEBits.of(fixtures.appending(path: "missing.exe")))
    }

    func testAGameIs32BitWhenEveryWindowsProgramSteamStartsIs32Bit() throws {
        let dir = try folder(["Game.exe": "game32.exe", "bin/Tool.exe": "game32.exe", "x64/Game.exe": "game64.exe"])
        XCTAssertEqual(GameProgram.bits(installFolder: dir, executables: ["Game.exe", "bin\\Tool.exe"]), .bits32)
        XCTAssertEqual(GameProgram.bits(installFolder: dir, executables: ["Game.exe", "x64\\Game.exe"]), .bits64)
        XCTAssertEqual(GameProgram.bits(installFolder: dir, executables: ["Game.exe", "Gone.exe"]), .bits32,
                       "a launch entry whose file is not installed, such as another language's program, is left out")
    }

    func testAGameWhoseProgramCannotBeReadSaysWhy() throws {
        let dir = try folder(["Game.exe": "game32.exe"])
        guard case let .unknown(why) = GameProgram.bits(installFolder: dir, executables: []) else { return XCTFail("not unknown") }
        XCTAssertTrue(why.contains("no Windows launch entry"), why)
        guard case let .unknown(missing) = GameProgram.bits(installFolder: dir, executables: ["Gone.exe"]) else { return XCTFail("not unknown") }
        XCTAssertTrue(missing.contains("Gone.exe"), missing)
        guard case let .unknown(noFolder) = GameProgram.bits(installFolder: nil, executables: ["Game.exe"]) else { return XCTFail("not unknown") }
        XCTAssertTrue(noFolder.contains("install folder"), noFolder)
    }

    func testA32BitGameNeverGetsTheAppleSiliconEngine() {
        for game in EngineChoice.allCases {
            for general in EngineChoice.allCases {
                XCTAssertEqual(EngineChoice.resolve(game: game, general: general, appleSiliconMac: true, appleSiliconEngine: true,
                                                    verifiedEngine: "arm64-r33", measured: .appleSilicon, program32Bit: true), .intel,
                               "game \(game), general \(general)")
            }
        }
        XCTAssertEqual(EngineChoice.resolve(game: .automatic, general: .automatic, appleSiliconMac: true, appleSiliconEngine: true,
                                            verifiedEngine: "arm64-r33", measured: nil, program32Bit: false), .appleSilicon)
    }
}
