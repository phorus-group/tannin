import XCTest
@testable import TanninKit

final class SteamInstallScriptsTests: XCTestCase {
    private var root: URL!
    private var driveC: URL { root.appending(path: "bottle/drive_c") }
    private var steam: URL { driveC.appending(path: "Program Files (x86)/Steam") }
    private var shared: URL { steam.appending(path: "steamapps/common/Steamworks Shared/_CommonRedist") }

    override func setUpWithError() throws {
        root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/install-scripts-\(UUID().uuidString)")
        try write("", to: steam.appending(path: "steam.exe"))
        try FileManager.default.createDirectory(at: driveC.appending(path: "windows/system32"), withIntermediateDirectories: true)
        try write(manifest(620, dir: "testgame", more: #""SharedDepots" { "228989" "228980" }"#), to: steam.appending(path: "steamapps/appmanifest_620.acf"))
        try write(manifest(228980, dir: "Steamworks Shared",
                           more: #""InstallScripts" { "228989" "_CommonRedist\\vcredist\\2022\\installscript.vdf" "228990" "_CommonRedist\\DirectX\\installscript.vdf" }"#),
                  to: steam.appending(path: "steamapps/appmanifest_228980.acf"))
        try write(#"""
        "InstallScript" { "Run Process" {
            "x86 14.52" { "HasRunKey" "HKEY_LOCAL_MACHINE\\Software\\Valve\\Steam\\Apps\\CommonRedist\\vcredist\\2022" "process 1" "%INSTALLDIR%\\_CommonRedist\\vcredist\\2022\\x86.cmd" }
            "x64 14.52" { "HasRunKey" "HKEY_LOCAL_MACHINE\\Software\\Valve\\Steam\\Apps\\CommonRedist\\vcredist\\2022" "process 1" "%INSTALLDIR%\\_CommonRedist\\vcredist\\2022\\x64.cmd" } } }
        """#, to: shared.appending(path: "vcredist/2022/installscript.vdf"))
        try write("@ECHO OFF\r\nstart /w \"\" \"%~dp0\\VC_redist.x86.exe\" /q\r\n", to: shared.appending(path: "vcredist/2022/x86.cmd"))
        try write("@ECHO OFF\r\nstart /w \"\" \"%~dp0\\VC_redist.x64.exe\" /q\r\n", to: shared.appending(path: "vcredist/2022/x64.cmd"))
        try pe32().write(to: shared.appending(path: "vcredist/2022/VC_redist.x86.exe"))
    }

    override func tearDown() { try? FileManager.default.removeItem(at: root) }

    func testTheScriptsOfAGameAreItsOwnAndThoseOfItsSharedDepots() throws {
        let scripts = SteamInstallScripts.scripts(for: 620, steamRoot: steam, bottleURL: root.appending(path: "bottle"))
        XCTAssertEqual(scripts.map(\.file.lastPathComponent), ["installscript.vdf"])
        let steps = try XCTUnwrap(scripts.first).steps
        XCTAssertEqual(steps.map(\.name), ["x86 14.52", "x64 14.52"])
        XCTAssertEqual(steps.map(\.program?.lastPathComponent), ["VC_redist.x86.exe", "VC_redist.x64.exe"])
        XCTAssertEqual(scripts[0].steps[0].arguments, [])
        XCTAssertEqual(steps.first?.doneKey, #"HKEY_LOCAL_MACHINE\Software\Wow6432Node\Valve\Steam\Apps\CommonRedist\vcredist\2022"#)
    }

    func testTheX64LibrariesComeOutOfTheInstallerAndWinesOwnAreReplaced() throws {
        let inner = cabinet(["msvcp140.dll_amd64": Data("native x64".utf8), "mfc140.dll_amd64": Data("native mfc".utf8), "msvcp140.dll_arm64": Data("wrong".utf8)])
        let bundle = pe32() + Data("stub".utf8) + cabinet(["u0": Data("ux".utf8)]) + cabinet(["a0": Data("msi".utf8), "a1": inner])
        let exe = shared.appending(path: "vcredist/2022/VC_redist.x64.exe")
        try bundle.write(to: exe)
        let system32 = driveC.appending(path: "windows/system32")
        var builtin = Data(count: 0x40); builtin.append(Data("Wine builtin DLL".utf8)); builtin.append(Data(count: 64))
        try builtin.write(to: system32.appending(path: "msvcp140.dll"))
        let names = try SteamInstallScripts.provideX64Libraries(from: exe, driveC: driveC)
        XCTAssertEqual(names.sorted(), ["mfc140.dll", "msvcp140.dll"])
        XCTAssertEqual(try String(contentsOf: system32.appending(path: "msvcp140.dll"), encoding: .utf8), "native x64")
        XCTAssertEqual(try String(contentsOf: system32.appending(path: "mfc140.dll"), encoding: .utf8), "native mfc")
    }

    func testDirectXGivesItsX64Libraries() throws {
        let exe = shared.appending(path: "DirectX/DXSETUP.exe")
        try FileManager.default.createDirectory(at: exe.deletingLastPathComponent(), withIntermediateDirectories: true)
        try pe32().write(to: exe)
        try cabinet(["d3dx9_43.dll": Data("native d3dx9".utf8), "d3dx9_43_x64.inf": Data("inf".utf8)]).write(to: exe.deletingLastPathComponent().appending(path: "Jun2010_d3dx9_43_x64.cab"))
        try cabinet(["d3dx9_43.dll": Data("x86".utf8)]).write(to: exe.deletingLastPathComponent().appending(path: "Jun2010_d3dx9_43_x86.cab"))
        XCTAssertEqual(try SteamInstallScripts.provideX64Libraries(from: exe, driveC: driveC), ["d3dx9_43.dll"])
        XCTAssertEqual(try String(contentsOf: driveC.appending(path: "windows/system32/d3dx9_43.dll"), encoding: .utf8), "native d3dx9")
    }

    func testTheRegistryFileMarksTheStepsAndWritesTheKeysOfTheGame() throws {
        let game = steam.appending(path: "steamapps/common/testgame")
        try write(#"""
        "InstallScript" {
            "Registry" { "HKEY_LOCAL_MACHINE\\Software\\testgame" { "string" { "Install Dir" "%INSTALLDIR%" "english" { "Language" "en" } } "dword" { "Installed" "1" } }
                         "HKEY_CURRENT_USER\\Software\\testgame" { "string" { "a" "b" } } }
            "Run Process" { "testtool" { "HasRunKey" "HKEY_LOCAL_MACHINE\\Software\\Valve\\Steam\\Apps\\620" "process 1" "%INSTALLDIR%\\tool.exe" "command 1" "/quiet" } } }
        """#, to: game.appending(path: "installscript.vdf"))
        try pe32().write(to: game.appending(path: "tool.exe"))
        let script = try XCTUnwrap(SteamInstallScripts.Script(file: game.appending(path: "installscript.vdf"), installFolder: game, windowsFolder: #"C:\games\testgame"#))
        let text = SteamInstallScripts.registryFile(for: [script], steps: script.steps)
        XCTAssertTrue(text.hasPrefix("Windows Registry Editor Version 5.00\r\n"))
        XCTAssertTrue(text.contains("[HKEY_LOCAL_MACHINE\\Software\\Wow6432Node\\testgame]\r\n\"Install Dir\"=\"C:\\\\games\\\\testgame\"\r\n\"Language\"=\"en\"\r\n\"Installed\"=dword:00000001\r\n"), text)
        XCTAssertTrue(text.contains("[HKEY_CURRENT_USER\\Software\\testgame]\r\n\"a\"=\"b\"\r\n"), text)
        XCTAssertTrue(text.contains("[HKEY_LOCAL_MACHINE\\Software\\Wow6432Node\\Valve\\Steam\\Apps\\620]\r\n\"testtool\"=dword:00000001\r\n"), text)
    }

    func testAStepThatIsMarkedIsNotPending() throws {
        let scripts = SteamInstallScripts.scripts(for: 620, steamRoot: steam, bottleURL: root.appending(path: "bottle"))
        let hive = "WINE REGISTRY Version 2\n\n[Software\\\\Wow6432Node\\\\Valve\\\\Steam\\\\Apps\\\\CommonRedist\\\\vcredist\\\\2022] 1\n\"x86 14.52\"=dword:00000001\n"
        XCTAssertEqual(SteamInstallScripts.pending(in: scripts, systemRegistry: hive).map(\.name), ["x64 14.52"])
        XCTAssertEqual(SteamInstallScripts.pending(in: scripts, systemRegistry: "").map(\.name), ["x86 14.52", "x64 14.52"])
    }

    private func manifest(_ appid: Int, dir: String, more: String) -> String {
        "\"AppState\" { \"appid\" \"\(appid)\" \"name\" \"testname\" \"StateFlags\" \"4\" \"installdir\" \"\(dir)\" \(more) }"
    }

    private func write(_ text: String, to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: file, atomically: true, encoding: .utf8)
    }

    private func pe32() -> Data {
        var d = Data(count: 0x80); d[0] = 0x4d; d[1] = 0x5a; d[0x3c] = 0x80
        d.append(contentsOf: [0x50, 0x45, 0, 0, 0x4c, 0x01]); d.append(Data(count: 32))
        return d
    }

    private func cabinet(_ files: [String: Data]) -> Data {
        func u16(_ v: Int) -> Data { withUnsafeBytes(of: UInt16(v).littleEndian) { Data($0) } }
        func u32(_ v: Int) -> Data { withUnsafeBytes(of: UInt32(v).littleEndian) { Data($0) } }
        let list = files.sorted { $0.key < $1.key }
        var entries = Data(), body = Data()
        for (name, data) in list {
            for part in [u32(data.count), u32(body.count), u16(0), u16(0x5a21), u16(0), u16(0x20), Data(name.utf8), Data([0])] { entries.append(part) }
            body += data
        }
        let firstFile = 36 + 8, firstData = firstFile + entries.count
        let total = firstData + 8 + body.count
        var header = Data("MSCF".utf8)
        for part in [u32(0), u32(total), u32(0), u32(firstFile), u32(0), Data([3, 1]), u16(1), u16(list.count), u16(0), u16(1), u16(0),
                     u32(firstData), u16(1), u16(0), entries, u32(0), u16(body.count), u16(body.count), body] { header.append(part) }
        return header
    }
}
