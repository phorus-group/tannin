import Foundation

public enum EngineUpgrade {
    public static func isNewer(_ id: String, than other: String) -> Bool {
        let calendar = #"^([a-z0-9]+)-(\d{4}\.\d+\.\d+)$"#
        if id.range(of: calendar, options: .regularExpression) != nil, other.range(of: calendar, options: .regularExpression) != nil {
            let a = id.split(separator: "-"), b = other.split(separator: "-")
            return a[0] == b[0] && a[1].compare(b[1], options: .numeric) == .orderedDescending
        }
        if id.range(of: calendar, options: .regularExpression) != nil, other.range(of: #"^([a-z0-9]+)-r\d+$"#, options: .regularExpression) != nil {
            return id.split(separator: "-")[0] == other.split(separator: "-")[0]
        }
        guard let line = EngineManifest.line(of: id), line == EngineManifest.line(of: other),
              let new = EngineManifest.revision(of: id), let old = EngineManifest.revision(of: other) else { return false }
        return new > old
    }

    public static func movable(_ bottles: [Bottle], to fresh: String) -> [Bottle] {
        bottles.filter { !$0.settings.engineExplicit && isNewer(fresh, than: $0.settings.engineID) }
    }

    public static func backupFolder(paths: TanninPaths, engineID: String, date: Date = Date()) -> URL {
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.dateFormat = "yyyy-MM-dd"
        return paths.home.appending(path: "tannin-backups/\(day.string(from: date))-before-engine-\(engineID)")
    }

    public struct CopyFailed: LocalizedError {
        public let bottle: String
        public let reason: String
        public var errorDescription: String? { "the bottle \(bottle) is not moved: its saves and settings were not copied: \(reason)" }
    }

    private static func discard(_ backup: URL) {
        try? FileManager.default.removeItem(at: backup)
        rmdir(backup.deletingLastPathComponent().path)
    }

    @discardableResult
    public static func backUp(_ bottle: Bottle, into folder: URL) throws -> URL {
        let fm = FileManager.default
        var target = folder.appending(path: bottle.settings.name)
        var n = 2
        while fm.fileExists(atPath: target.path) {
            target = folder.appending(path: "\(bottle.settings.name)-\(n)")
            n += 1
        }
        do {
            try copy(bottle, to: target)
        } catch {
            discard(target)
            throw CopyFailed(bottle: bottle.settings.name, reason: error.localizedDescription)
        }
        return target
    }

    private static func copy(_ bottle: Bottle, to target: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: target, withIntermediateDirectories: true)
        var sources = [bottle.settingsURL]
        let users = bottle.driveC.appending(path: "users")
        for user in (try? fm.contentsOfDirectory(at: users, includingPropertiesForKeys: nil)) ?? [] {
            for name in ["AppData", "Documents"] {
                let folder = user.appending(path: name)
                let link = (try? folder.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink ?? false
                if !link, fm.fileExists(atPath: folder.path) { sources.append(folder) }
            }
        }
        sources.append(bottle.driveC.appending(path: "Program Files (x86)/Steam/userdata"))
        let base = bottle.url.standardizedFileURL.path
        for source in sources where fm.fileExists(atPath: source.path) {
            let relative = String(source.standardizedFileURL.path.dropFirst(base.count + 1))
            let destination = target.appending(path: relative)
            try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fm.copyItem(at: source, to: destination)
        }
    }

    public static func inUse(_ bottle: Bottle) -> Bool {
        ProcessTable.liveServer(forPrefix: bottle.url) != nil || !ProcessTable.processes(ofPrefix: bottle.url).isEmpty
    }

    public static func move(_ bottle: Bottle, to engineID: String, paths: TanninPaths, renderer: Renderer? = nil, date: Date = Date(),
                            inUse: (Bottle) -> Bool = EngineUpgrade.inUse) throws -> Bottle {
        try Bottle.withLock(bottle.url) {
            let current = try Bottle.load(bottle.url)
            guard current.settings.engineID == bottle.settings.engineID, movable([current], to: engineID).count == 1 else {
                throw TanninError.failed("the bottle \(current.settings.name) is not moved: its engine was chosen or changed")
            }
            guard !inUse(current) else { throw TanninError.failed("the bottle \(current.settings.name) is not moved: a program is running in it") }
            let backup = try backUp(current, into: backupFolder(paths: paths, engineID: engineID, date: date))
            do {
                guard !inUse(current) else { throw TanninError.failed("the bottle \(current.settings.name) is not moved: a program started during the move") }
                var latest = try Bottle.load(bottle.url)
                guard latest.settings.engineID == current.settings.engineID, movable([latest], to: engineID).count == 1 else {
                    throw TanninError.failed("the bottle \(latest.settings.name) is not moved: its engine was chosen during the backup")
                }
                latest.settings.engineID = engineID
                if let renderer, !latest.settings.rendererExplicit { latest.settings.renderer = renderer }
                try latest.save()
                return latest
            } catch {
                discard(backup)
                throw error
            }
        }
    }

    public static func blockedFile(in engine: InstalledEngine) -> URL? {
        let fm = FileManager.default
        guard let files = fm.enumerator(at: engine.root, includingPropertiesForKeys: [.isRegularFileKey]) else { return nil }
        for case let file as URL in files {
            let ext = file.pathExtension
            guard ext == "so" || ext == "dylib" || ext.isEmpty,
                  (try? file.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true,
                  getxattr(file.path, "com.apple.quarantine", nil, 0, 0, XATTR_NOFOLLOW) >= 0 else { continue }
            return file
        }
        return refusedLaunch(of: engine.root.appending(path: "engine/bin/wineserver"))
    }

    static func refusedLaunch(of binary: URL) -> URL? {
        guard FileManager.default.isExecutableFile(atPath: binary.path) else { return nil }
        let process = Process()
        process.executableURL = binary
        process.arguments = ["--version"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return binary }
        let deadline = Date().addingTimeInterval(10)
        while process.isRunning, Date() < deadline { usleep(50_000) }
        if process.isRunning { process.terminate(); return nil }
        return process.terminationReason == .uncaughtSignal && process.terminationStatus == SIGKILL ? binary : nil
    }
}
