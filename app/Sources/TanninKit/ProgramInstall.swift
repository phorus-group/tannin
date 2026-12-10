import Foundation

public enum ProgramInstall {
    static let installerWords = ["setup", "install"]
    static let helperWords = ["unins", "uninstall", "setup", "install", "redist", "dxsetup", "crashhandler", "crashreport", "crashpad"]

    public static func isInstaller(_ file: URL) -> Bool {
        let name = file.lastPathComponent.lowercased()
        return file.pathExtension.lowercased() == "msi" || installerWords.contains { name.contains($0) }
    }

    public static func programs(in driveC: URL) -> Set<String> {
        let base = driveC.standardizedFileURL.path + "/"
        let skipped = Set(["windows", "program files (x86)/steam/steamapps"])
        guard let files = FileManager.default.enumerator(at: driveC, includingPropertiesForKeys: [.isDirectoryKey],
                                                         options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return [] }
        var found: Set<String> = []
        for case let url as URL in files {
            let relative = String(url.standardizedFileURL.path.dropFirst(base.count))
            if skipped.contains(relative.lowercased()) { files.skipDescendants(); continue }
            if url.pathExtension.lowercased() == "exe" { found.insert(relative) }
        }
        return found
    }

    public static func added(before: Set<String>, after: Set<String>) -> [String] {
        after.subtracting(before).filter { path in
            let name = (path as NSString).lastPathComponent.lowercased()
            return !helperWords.contains { name.contains($0) }
        }.sorted()
    }

    @discardableResult
    public static func pin(_ file: URL, in bottle: Bottle, paths: TanninPaths = TanninPaths()) throws -> Pin {
        let store = BottleStore(paths: paths)
        var current = (try? Bottle.load(bottle.url)) ?? bottle
        let path = Pin.storagePath(for: file, driveC: current.driveC)
        if let existing = current.settings.pins.first(where: { $0.path == path }) { return existing }
        var name = file.deletingPathExtension().lastPathComponent
        let taken = Set(current.settings.pins.map { $0.name.lowercased() })
        var n = 2
        while taken.contains(name.lowercased()) { name = "\(file.deletingPathExtension().lastPathComponent) \(n)"; n += 1 }
        let pin = Pin(name: name, path: path)
        current.settings.pins.append(pin)
        try store.update(current)
        return pin
    }

    public static func waitForInstaller(prefix: URL, before: Set<pid_t>, poll: Duration = .seconds(2), limit: TimeInterval = 4 * 3600) async {
        let end = Date().addingTimeInterval(limit)
        while Date() < end {
            let left = Set(ProcessTable.processes(ofPrefix: prefix)).subtracting(before)
                .filter { !ProcessTable.isPlumbing($0, prefix: prefix) }
            if left.isEmpty { return }
            try? await Task.sleep(for: poll)
        }
    }
}
