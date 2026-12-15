import Foundation
import XCTest
@testable import TanninKit
@testable import TanninApp

@MainActor
final class TestSteamHome {
    let root: URL
    let paths: TanninPaths
    let engine: InstalledEngine
    let bottle: Bottle
    private var processes: [Process] = []

    init(engineID: String = "testengine") throws {
        root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: ".build/tannin-test-home-\(UUID().uuidString)")
        paths = TanninPaths(home: root)
        engine = InstalledEngine(
            manifest: EngineManifest(id: engineID, displayName: "Test", arch: "x86_64", minMacOS: "14.0", components: [:]),
            root: root.appending(path: "engine"))
        var settings = BottleSettings(name: AppModel.steamBottleName, engineID: engine.id)
        settings.renderer = .wined3d
        settings.recipes = ["steam"]
        settings.pins = [Pin(name: "Steam", path: SteamPlay.steamPath)]
        bottle = Bottle(url: paths.bottle(AppModel.steamBottleName), settings: settings)
        try FileManager.default.createDirectory(at: steamapps, withIntermediateDirectories: true)
        try Data().write(to: steamRoot.appending(path: "steam.exe"))
        try bottle.save()
    }

    var steamRoot: URL { bottle.driveC.appending(path: SteamPlay.steamPath).deletingLastPathComponent() }
    var helper: URL { root.appending(path: "helper/\(WineLoaderHelper.bundleName)/Contents/MacOS/wine") }
    var steamapps: URL { steamRoot.appending(path: "steamapps") }

    @discardableResult
    func installEngine(_ id: String) throws -> InstalledEngine {
        let manifest = EngineManifest(id: id, displayName: id, arch: "x86_64", minMacOS: "14.0", components: [:])
        let engine = InstalledEngine(manifest: manifest, root: paths.engine(id))
        for file in InstalledEngine.requiredFiles(for: manifest) {
            let url = engine.root.appending(path: file)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        try JSONEncoder().encode(manifest).write(to: engine.root.appending(path: "manifest.json"))
        return engine
    }

    @discardableResult
    func installARM64Engine(_ id: String = "arm64-r30") throws -> InstalledEngine {
        var manifest = EngineManifest(id: id, displayName: id, arch: "arm64", minMacOS: "14.0", components: [:])
        manifest.direct3D9 = "wined3d"
        let engine = InstalledEngine(manifest: manifest, root: paths.engine(id))
        for file in InstalledEngine.requiredFiles(for: manifest) + ["engine/share/vulkan/icd.d/kosmickrisp_icd.json", "engine/share/vulkan/icd.d/moltenvk_icd.json", "engine/lib/dxvk/aarch64-windows/d3d11.dll"] {
            let url = engine.root.appending(path: file)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        try FileManager.default.createDirectory(at: helper.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: helper)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: helper.path)
        let link = engine.engineDir.appending(path: "lib/wine/\(manifest.unixLibDir)/wine")
        try FileManager.default.createSymbolicLink(atPath: link.path, withDestinationPath: helper.path)
        try JSONEncoder().encode(manifest).write(to: engine.root.appending(path: "manifest.json"))
        return engine
    }

    func model() -> AppModel {
        let model = AppModel(paths: paths, startServices: false)
        model.engine = engine
        model.reloadBottles()
        return model
    }

    func install(appid: Int, name: String = "testgame", installdir: String = "testgame", downloading: Bool = false) throws {
        try FileManager.default.createDirectory(at: steamapps.appending(path: "common/\(installdir)"), withIntermediateDirectories: true)
        let acf = """
        "AppState"
        {
        \t"appid"\t\t"\(appid)"
        \t"name"\t\t"\(name)"
        \t"StateFlags"\t\t"\(downloading ? 1026 : 4)"
        \t"installdir"\t\t"\(installdir)"
        \t"SizeOnDisk"\t\t"1000"
        \t"BytesToDownload"\t\t"\(downloading ? 1000 : 0)"
        \t"BytesDownloaded"\t\t"\(downloading ? 500 : 0)"
        }
        """
        try acf.write(to: steamapps.appending(path: "appmanifest_\(appid).acf"), atomically: true, encoding: .utf8)
    }

    func setLaunchProgram(appid: Int, executable: String, fixture: String, installdir: String = "testgame") throws {
        let pe = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: "Fixtures/pe/\(fixture)")
        let target = steamapps.appending(path: "common/\(installdir)/" + executable.replacingOccurrences(of: "\\", with: "/"))
        try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? FileManager.default.removeItem(at: target)
        try FileManager.default.copyItem(at: pe, to: target)
        func le32(_ v: UInt32) -> [UInt8] { withUnsafeBytes(of: v.littleEndian) { Array($0) } }
        func str(_ k: String, _ v: String) -> [UInt8] { [0x01] + Array(k.utf8) + [0] + Array(v.utf8) + [0] }
        func obj(_ k: String, _ body: [UInt8]) -> [UInt8] { [0x00] + Array(k.utf8) + [0] + body + [0x08] }
        let kv = obj("appinfo", obj("common", str("name", "testgame") + str("type", "game"))
            + obj("config", obj("launch", obj("0", str("executable", executable) + obj("config", str("oslist", "windows")))))) + [0x08]
        let header = [UInt8](repeating: 0, count: 4 + 4 + 8 + 20 + 4 + 20)
        let entry = le32(UInt32(appid)) + le32(UInt32(header.count + kv.count)) + header + kv
        let file = le32(SteamAppInfo.magic28) + le32(1) + entry + le32(0)
        try FileManager.default.createDirectory(at: steamRoot.appending(path: "appcache"), withIntermediateDirectories: true)
        try Data(file).write(to: steamRoot.appending(path: "appcache/appinfo.vdf"))
    }

    @discardableResult
    func startGame(in second: Bottle) throws -> Process {
        let folder = steamapps.appending(path: "common/testgame")
        let game = folder.appending(path: "game.exe")
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/bin/sleep"), to: game)
        try Shell.run("/usr/bin/codesign", ["--force", "--sign", "-", game.path])
        let process = Process()
        process.executableURL = game
        process.arguments = ["60"]
        process.environment = ["WINEPREFIX": second.url.path]
        process.currentDirectoryURL = folder
        try process.run()
        processes.append(process)
        return process
    }

    @discardableResult
    func startGame(installdir: String = "testgame") throws -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "sleep 60; true", "C:\\Program Files (x86)\\Steam\\steamapps\\common\\\(installdir)\\game.exe"]
        process.environment = ["WINEPREFIX": bottle.url.path]
        process.currentDirectoryURL = bottle.driveC
        try process.run()
        processes.append(process)
        return process
    }

    @discardableResult
    func startSteam(respawning: Bool = false) throws -> Process {
        let steam = steamRoot.appending(path: "steam.exe")
        try? FileManager.default.removeItem(at: steam)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/bin/sleep"), to: steam)
        try Shell.run("/usr/bin/codesign", ["--force", "--sign", "-", steam.path])
        let process = Process()
        process.executableURL = respawning ? URL(fileURLWithPath: "/bin/sh") : steam
        process.arguments = respawning ? ["-c", "for i in 1 2 3 4 5 6 7 8 9 10; do \"$0\" 30; done", steam.path] : ["60"]
        process.environment = ["WINEPREFIX": bottle.url.path, "WINEMSYNC": "0", "WINEESYNC": "0"]
        process.currentDirectoryURL = bottle.driveC
        try process.run()
        processes.append(process)
        return process
    }

    func installWineStandIn(in engine: InstalledEngine, programCase: String = "") throws {
        let bin = engine.engineDir.appending(path: "bin")
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        let steam = steamRoot.appending(path: "steam.exe")
        try? FileManager.default.removeItem(at: steam)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/bin/sleep"), to: steam)
        try Shell.run("/usr/bin/codesign", ["--force", "--sign", "-", steam.path])
        try writeStandIn("""
        *[Ss]team.exe) [ "$2" = -shutdown ] || TANNIN_TEST_ENGINE=\(engine.id) exec "$1" 60 ;;
        \(programCase)
        """, to: ["wine", "wineserver"].map { bin.appending(path: $0) })
        let dll = engine.engineDir.appending(path: "lib/wine/dxgi/dxmt/x86_64-windows/d3d11.dll")
        try FileManager.default.createDirectory(at: dll.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(MetalFXUpscaling.limitVariable.utf8).write(to: dll)
    }

    private func writeStandIn(_ cases: String, to files: [URL]) throws {
        let script = """
        #!/bin/sh
        case "$1" in
        \(cases)
        esac
        exit 0
        """
        for file in files {
            try? FileManager.default.removeItem(at: file)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try script.write(to: file, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        }
    }

    func installSecondSteam(_ name: String, engine: InstalledEngine) throws -> Bottle {
        var settings = BottleSettings(name: name, engineID: engine.id)
        settings.renderer = .dxvk
        settings.pins = [Pin(name: "Steam", path: SteamPlay.steamPath)]
        let second = Bottle(url: paths.bottle(name), settings: settings)
        let steam = second.driveC.appending(path: SteamPlay.steamPath)
        try FileManager.default.createDirectory(at: steam.deletingLastPathComponent(), withIntermediateDirectories: true)
        try second.save()
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/bin/sleep"), to: steam)
        try Shell.run("/usr/bin/codesign", ["--force", "--sign", "-", steam.path])
        try "\"ActiveUser\"=dword:00000001\n".write(to: second.url.appending(path: "user.reg"), atomically: true, encoding: .utf8)
        try writeStandIn("""
        *[Ss]team.exe)
          echo "$2" >> "$WINEPREFIX/asked.txt"
          case "$2" in -shutdown) pkill -f "steam.exe 60" ;; steam:*) ;; *) exec "$1" 60 ;; esac ;;
        """, to: [helper, engine.engineDir.appending(path: "bin/wineserver")])
        return second
    }

    func runningSteamEnvironment(within seconds: Double = 20) async throws -> [String: String]? {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            if let env = WineRunner(paths: paths, engine: engine, bottle: bottle).runningSteamEnvironment() { return env }
            try await Task.sleep(for: .milliseconds(100))
        }
        return nil
    }

    func stop(_ process: Process) {
        if process.isRunning { process.terminate() }
        process.waitUntilExit()
    }

    func tearDown() {
        for process in processes { stop(process) }
        _ = ProcessTable.terminate(ProcessTable.processes(ofPrefix: bottle.url))
        try? FileManager.default.removeItem(at: root)
    }
}
