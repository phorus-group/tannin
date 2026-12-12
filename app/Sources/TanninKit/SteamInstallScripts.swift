import Foundation

enum SteamInstallScripts {
    struct Step: Equatable {
        let name: String
        let doneKey: String
        let program: URL?
        let arguments: [String]
    }

    struct Script {
        let file: URL
        let steps: [Step]
        let registry: [(key: String, values: [String])]

        init?(file: URL, installFolder: URL, windowsFolder: String) {
            guard let text = try? String(contentsOf: file, encoding: .utf8),
                  let root = TextKeyValues.parse(text).child("InstallScript") else { return nil }
            self.file = file
            steps = (root.child("Run Process")?.children ?? []).compactMap { name, block in
                guard let key = block.child("HasRunKey")?.string.flatMap(SteamInstallScripts.registryKey) else { return nil }
                return Step(name: name, doneKey: key, program: block.child("process 1")?.string.flatMap { SteamInstallScripts.program($0, in: installFolder) },
                            arguments: block.child("command 1")?.string?.replacingOccurrences(of: "%INSTALLDIR%", with: windowsFolder, options: .caseInsensitive)
                                .split(separator: " ").map(String.init) ?? [])
            }
            registry = (root.child("Registry")?.children ?? []).compactMap { key, block in
                guard let key = SteamInstallScripts.registryKey(key) else { return nil }
                let fill = { (text: String) in text.replacingOccurrences(of: "%INSTALLDIR%", with: windowsFolder, options: .caseInsensitive) }
                var values: [String] = []
                for (kind, entries) in block.children {
                    for (name, node) in entries.children.flatMap({ $0.value.string == nil ? ($0.key.caseInsensitiveCompare("english") == .orderedSame ? $0.value.children : []) : [$0] }) {
                        guard let value = node.string.map(fill) else { continue }
                        switch kind.lowercased() {
                        case "string": values.append("\(SteamInstallScripts.quoted(name))=\(SteamInstallScripts.quoted(value))")
                        case "dword": if let number = UInt32(value) { values.append("\(SteamInstallScripts.quoted(name))=dword:\(String(format: "%08x", number))") }
                        default: break
                        }
                    }
                }
                return values.isEmpty ? nil : (key, values)
            }
        }
    }

    static func scripts(for appid: Int, steamRoot: URL, bottleURL: URL) -> [Script] {
        let folders = SteamLibrary.libraryFolders(steamRoot: steamRoot, bottleURL: bottleURL).map { $0.appending(path: "steamapps").resolvingSymlinksInPath() }
        func app(_ id: String) -> (state: TextKeyValues.Node, folder: URL)? {
            for folder in folders {
                guard let text = try? String(contentsOf: folder.appending(path: "appmanifest_\(id).acf"), encoding: .utf8),
                      let state = TextKeyValues.parse(text).child("AppState"), let name = state.child("installdir")?.string else { continue }
                return (state, folder.appending(path: "common/\(name)"))
            }
            return nil
        }
        guard let game = app(String(appid)) else { return [] }
        var found = (game.state.child("InstallScripts")?.children ?? []).compactMap { $0.value.string }.map { (game.folder, $0) }
        for (depot, owner) in game.state.child("SharedDepots")?.children ?? [] {
            guard let shared = owner.string.flatMap(app), let path = shared.state.child("InstallScripts")?.child(depot)?.string else { continue }
            found.append((shared.folder, path))
        }
        return found.compactMap { folder, path in
            Script(file: file(path, in: folder), installFolder: folder,
                   windowsFolder: WineReparsePoint.windowsPath(for: folder, driveC: bottleURL.appending(path: "drive_c")))
        }
    }

    static func pending(in scripts: [Script], systemRegistry: String) -> [Step] {
        scripts.flatMap(\.steps).filter { step in
            let key = step.doneKey.replacingOccurrences(of: #"HKEY_LOCAL_MACHINE\"#, with: "")
            return RegistryText.value(in: systemRegistry, key: key, name: step.name).flatMap(RegistryText.dword) ?? 0 == 0
        }
    }

    static func missingRegistry(in scripts: [Script], systemRegistry: String, userRegistry: String) -> Bool {
        scripts.flatMap(\.registry).contains { key, values in
            let machine = key.hasPrefix(#"HKEY_LOCAL_MACHINE\"#)
            let path = key.replacingOccurrences(of: machine ? #"HKEY_LOCAL_MACHINE\"# : #"HKEY_CURRENT_USER\"#, with: "")
            return values.contains { value in
                guard let name = value.dropFirst().split(separator: "\"", maxSplits: 1).first else { return false }
                return RegistryText.value(in: machine ? systemRegistry : userRegistry, key: path, name: String(name)) == nil
            }
        }
    }

    static func is64Bit(_ program: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: program) else { return false }
        defer { try? handle.close() }
        guard let head = try? handle.read(upToCount: 0x40), head.count == 0x40, head.starts(with: Data("MZ".utf8)) else { return false }
        let start = (0..<4).reduce(0) { $0 | UInt64(head[0x3c + $1]) << (8 * $1) }
        guard (try? handle.seek(toOffset: start + 4)) != nil, let machine = try? handle.read(upToCount: 2), machine.count == 2 else { return false }
        return machine == Data([0x64, 0x86]) || machine == Data([0x64, 0xaa])
    }

    static func registryFile(for scripts: [Script], steps: [Step], more: [(key: String, values: [String])] = []) -> String {
        let keys = scripts.flatMap(\.registry) + more + steps.map { ($0.doneKey, ["\(quoted($0.name))=dword:00000001"]) }
        return (["Windows Registry Editor Version 5.00", ""] + keys.flatMap { ["[\($0.key)]"] + $0.values + [""] }).joined(separator: "\r\n") + "\r\n"
    }

    static func provideX64Libraries(from installer: URL, driveC: URL) throws -> [String] {
        let name = installer.lastPathComponent.lowercased()
        let work = driveC.deletingLastPathComponent().appending(path: "tannin-libraries-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: work) }
        var libraries: [String: URL] = [:]
        if name == "dxsetup.exe" {
            let cabinets = try FileManager.default.contentsOfDirectory(at: installer.deletingLastPathComponent(), includingPropertiesForKeys: nil)
                .filter { $0.lastPathComponent.lowercased().hasSuffix("_x64.cab") }.sorted { $0.lastPathComponent < $1.lastPathComponent }
            for cabinet in cabinets {
                for file in try unpack(cabinet, under: work) where file.lastPathComponent.lowercased().firstMatch(of: #/^(d3dx\w+|d3dcompiler_\d+|d3dcsx_\d+)\.dll$/#) != nil {
                    libraries[file.lastPathComponent.lowercased()] = file
                }
            }
        } else if name.contains("redist") && name.contains("x64") {
            for cabinet in try cabinets(in: installer, under: work) {
                var files = try unpack(cabinet, under: work)
                for inner in files where try isCabinet(inner) { files += try unpack(inner, under: work) }
                for file in files {
                    if let match = file.lastPathComponent.firstMatch(of: #/^(.+\.dll)_amd64$/#) { libraries[match.1.lowercased()] = file }
                    if let match = file.lastPathComponent.firstMatch(of: #/^F_CENTRAL_(\w+)_x64$/#) { libraries[match.1.lowercased() + ".dll"] = file }
                }
            }
        }
        let system32 = driveC.appending(path: "windows/system32")
        for (name, file) in libraries where try isNewer(file, than: system32.appending(path: name)) {
            let target = system32.appending(path: name)
            try? FileManager.default.removeItem(at: target)
            try FileManager.default.moveItem(at: file, to: target)
        }
        return libraries.keys.sorted()
    }

    static func runtimeRecord(driveC: URL) -> (key: String, values: [String])? {
        guard let data = try? Data(contentsOf: driveC.appending(path: "windows/system32/vcruntime140.dll")), let v = version(data), v.0 == 14 else { return nil }
        return (#"HKEY_LOCAL_MACHINE\Software\Wow6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\x64"#,
                ["\"Installed\"=dword:00000001", "\"Major\"=dword:0000000e", "\"Minor\"=dword:\(String(format: "%08x", v.1))",
                 "\"Bld\"=dword:\(String(format: "%08x", v.2))", "\"Rbld\"=dword:00000000", "\"Version\"=\"v14.\(v.1).\(v.2).00\""])
    }

    private static func registryKey(_ raw: String) -> String? {
        let parts = raw.split(separator: "\\", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        let inner = parts[1]
        switch parts[0].uppercased() {
        case "HKEY_LOCAL_MACHINE_WOW64_64": return #"HKEY_LOCAL_MACHINE\"# + inner
        case "HKEY_LOCAL_MACHINE", "HKEY_LOCAL_MACHINE_WOW64_32":
            let lower = inner.lowercased()
            guard lower.hasPrefix(#"software\"#), !lower.hasPrefix(#"software\wow6432node"#) else { return #"HKEY_LOCAL_MACHINE\"# + inner }
            return #"HKEY_LOCAL_MACHINE\Software\Wow6432Node\"# + inner.dropFirst(9)
        case "HKEY_CURRENT_USER": return raw
        default: return nil
        }
    }

    private static func program(_ path: String, in folder: URL) -> URL? {
        let relative = path.replacingOccurrences(of: "%INSTALLDIR%", with: "", options: .caseInsensitive)
        let url = file(relative, in: folder)
        guard ["cmd", "bat"].contains(url.pathExtension.lowercased()), let text = try? String(contentsOf: url, encoding: .utf8) else { return url }
        guard let match = text.firstMatch(of: #/%~dp0\\*([^"%\r\n]+?\.(?:exe|msi))/#.ignoresCase()) else { return nil }
        return file(String(match.1), in: url.deletingLastPathComponent())
    }

    private static func file(_ windows: String, in folder: URL) -> URL {
        windows.split(whereSeparator: { $0 == "\\" || $0 == "/" }).reduce(folder) { $0.appending(path: String($1)) }
    }

    private static func quoted(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    private static func isCabinet(_ file: URL) throws -> Bool {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        return try handle.read(upToCount: 8) == cabinetStart
    }

    private static let cabinetStart = Data("MSCF".utf8) + Data(count: 4)

    private static func cabinets(in installer: URL, under work: URL) throws -> [URL] {
        let data = try Data(contentsOf: installer, options: .mappedIfSafe)
        var found: [URL] = [], from = data.startIndex
        while let start = data.range(of: cabinetStart, in: from..<data.endIndex)?.lowerBound, start + 12 <= data.endIndex {
            let size = (0..<4).reduce(0) { $0 | Int(data[start + 8 + $1]) << (8 * $1) }
            guard size > 36, start + size <= data.endIndex else { from = start + 4; continue }
            let file = work.appending(path: "part\(found.count).cab")
            try data[start..<start + size].write(to: file)
            found.append(file)
            from = start + size
        }
        return found
    }

    private static func unpack(_ cabinet: URL, under work: URL) throws -> [URL] {
        let folder = work.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Shell.run("/usr/bin/bsdtar", ["-xf", cabinet.path, "-C", folder.path])
        return try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
    }

    private static func version(_ data: Data) -> (Int, Int, Int, Int)? {
        guard let start = data.range(of: Data([0xbd, 0x04, 0xef, 0xfe]))?.lowerBound, start + 16 <= data.endIndex else { return nil }
        func word(_ at: Int) -> Int { Int(data[start + at]) | Int(data[start + at + 1]) << 8 }
        return (word(10), word(8), word(14), word(12))
    }

    private static func isNewer(_ file: URL, than installed: URL) throws -> Bool {
        guard let old = try? Data(contentsOf: installed, options: .mappedIfSafe) else { return true }
        let mark = old.dropFirst(0x40).prefix(20)
        if mark.starts(with: Data("Wine builtin DLL".utf8)) || mark.starts(with: Data("Wine placeholder DLL".utf8)) { return true }
        guard let a = version(try Data(contentsOf: file, options: .mappedIfSafe)), let b = version(old) else { return false }
        return a > b
    }
}

extension WineRunner {
    public func prepareSteamInstallScripts(appids: [Int], log: (@Sendable (String) -> Void)? = nil) async {
        guard engine.manifest.isNativeARM64, let root = SteamLibrary.steamRoot(of: bottle) else { return }
        var seen = Set<String>()
        let scripts = appids.flatMap { SteamInstallScripts.scripts(for: $0, steamRoot: root, bottleURL: bottle.url) }.filter { seen.insert($0.file.path).inserted }
        guard !scripts.isEmpty else { return }
        let hive = { (name: String) in (try? Data(contentsOf: bottle.url.appending(path: name))).map { String(decoding: $0, as: UTF8.self) } ?? "" }
        let system = hive("system.reg"), user = hive("user.reg")
        let steps = SteamInstallScripts.pending(in: scripts, systemRegistry: system)
        guard !steps.isEmpty || SteamInstallScripts.missingRegistry(in: scripts, systemRegistry: system, userRegistry: user) else { return }
        for step in steps {
            guard let program = step.program, FileManager.default.fileExists(atPath: program.path) else { continue }
            do {
                if SteamInstallScripts.is64Bit(program) {
                    let result = try await run([program.path] + step.arguments, renderer: .wined3d, label: "install-script", workingDirectory: program.deletingLastPathComponent())
                    log?("\(step.name): \(program.lastPathComponent) ended with \(result.exitStatus)")
                } else {
                    let names = try SteamInstallScripts.provideX64Libraries(from: program, driveC: bottle.driveC)
                    log?(names.isEmpty ? "\(step.name): \(program.lastPathComponent) is a 32-bit program and is left out on this engine"
                         : "\(step.name): put \(names.joined(separator: ", ")) into system32")
                }
            } catch {
                log?("note: \(step.name): \(error.localizedDescription)")
            }
        }
        do {
            let runtime = SteamInstallScripts.runtimeRecord(driveC: bottle.driveC).map { [$0] } ?? []
            let file = bottle.driveC.appending(path: "windows/temp/tannin-install-scripts.reg")
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data([0xff, 0xfe] + SteamInstallScripts.registryFile(for: scripts, steps: steps, more: runtime).utf16.flatMap { [UInt8($0 & 0xff), UInt8($0 >> 8)] }).write(to: file)
            defer { try? FileManager.default.removeItem(at: file) }
            let result = try await run(["regedit", "/S", #"C:\windows\temp\tannin-install-scripts.reg"#], renderer: .wined3d, label: "install-scripts")
            if result.exitStatus != 0 { log?("note: the install scripts were not recorded, regedit ended with \(result.exitStatus)") }
        } catch {
            log?("note: the install scripts were not recorded: \(error.localizedDescription)")
        }
    }
}
