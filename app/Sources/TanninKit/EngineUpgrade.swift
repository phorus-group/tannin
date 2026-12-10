import Foundation

public enum EngineUpgrade {
    public static func isNewer(_ id: String, than other: String) -> Bool {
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

    @discardableResult
    public static func backUp(_ bottle: Bottle, into folder: URL) throws -> URL {
        let fm = FileManager.default
        var target = folder.appending(path: bottle.settings.name)
        var n = 2
        while fm.fileExists(atPath: target.path) {
            target = folder.appending(path: "\(bottle.settings.name)-\(n)")
            n += 1
        }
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
        return target
    }

    public static func move(_ bottle: Bottle, to engineID: String, paths: TanninPaths, date: Date = Date()) throws -> Bottle {
        var current = (try? Bottle.load(bottle.url)) ?? bottle
        try backUp(current, into: backupFolder(paths: paths, engineID: engineID, date: date))
        current.settings.engineID = engineID
        try current.save()
        return current
    }
}
