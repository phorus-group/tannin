import CoreGraphics
import Foundation

public enum MacApps {
    public struct Entry: Equatable, Sendable {
        public let libraryID: String
        public let title: String
        public let link: URL
        public let program: URL?
        public let cover: URL?
        public init(libraryID: String, title: String, link: URL, program: URL?, cover: URL?) {
            self.libraryID = libraryID; self.title = title; self.link = link; self.program = program; self.cover = cover
        }
    }

    public struct Installed: Equatable, Sendable {
        public let url: URL
        public let bundleID: String
        public let name: String
        public let link: URL?
        public let framed: Bool?
    }

    public struct Changes: Equatable, Sendable {
        public var written: [URL] = []
        public var removed: [URL] = []
    }

    static let bundlePrefix = "app.tannin.stub."
    static let lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

    public static func shown(_ libraryID: String, defaultOn: Bool, overrides: [String: Bool]) -> Bool {
        overrides[libraryID] ?? defaultOn
    }

    public static func folder(environment: [String: String] = ProcessInfo.processInfo.environment) -> URL {
        let base = environment["TANNIN_HOME"].map { URL(fileURLWithPath: $0, isDirectory: true) }
            ?? FileManager.default.homeDirectoryForCurrentUser
        return base.appending(path: "Applications/Tannin", directoryHint: .isDirectory)
    }

    public static func installed(in folder: URL) -> [Installed] {
        let apps = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return apps.filter { $0.pathExtension == "app" }.sorted { $0.lastPathComponent < $1.lastPathComponent }.compactMap { app in
            guard let data = try? Data(contentsOf: app.appending(path: "Contents/Info.plist")),
                  let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                  let id = plist["CFBundleIdentifier"] as? String, id.hasPrefix(bundlePrefix) else { return nil }
            return Installed(url: app, bundleID: id, name: app.deletingPathExtension().lastPathComponent,
                             link: (plist["TanninLink"] as? String).flatMap(URL.init(string:)), framed: plist["TanninIconFrame"] as? Bool)
        }
    }

    @discardableResult
    public static func sync(wanted: [Entry], framed: Bool, folder: URL) throws -> Changes {
        var changes = Changes()
        var kept = Set<URL>()
        let present = installed(in: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var used = Set<String>()
        for entry in wanted {
            let id = MacAppStub.bundleID(for: entry.libraryID)
            let base = MacAppStub.appName(for: entry.title)
            var name = base
            var n = 2
            while used.contains(name.lowercased()) || {
                let path = folder.appending(path: "\(name).app").path
                return FileManager.default.fileExists(atPath: path) && !present.contains { $0.url.path == path }
            }() {
                name = "\(base) \(n)"
                n += 1
            }
            used.insert(name.lowercased())
            if let current = present.first(where: { $0.bundleID == id && $0.name == name }),
               current.link == entry.link, current.framed == framed {
                kept.insert(current.url)
                continue
            }
            let png = icon(for: entry, framed: framed).flatMap(TanninIconFrame.png)
            let app = try MacAppStub.write(title: entry.title, libraryID: entry.libraryID, url: entry.link, in: folder, iconPNG: png,
                                           framed: framed, name: name)
            _ = try? Shell.run(lsregister, ["-f", app.path])
            kept.insert(app)
            changes.written.append(app)
        }
        for app in present where !kept.contains(app.url) {
            _ = try? Shell.run(lsregister, ["-u", app.url.path])
            try FileManager.default.removeItem(at: app.url)
            changes.removed.append(app.url)
        }
        return changes
    }

    static func icon(for entry: Entry, framed: Bool) -> CGImage? {
        let exe = entry.program.flatMap { $0.hasDirectoryPath || $0.pathExtension.isEmpty ? PEIcon.bestExecutable(in: $0) : $0 }
        let program = exe.flatMap(PEIcon.png(from:)).flatMap(TanninIconFrame.load)
        let cover = entry.cover.flatMap { try? Data(contentsOf: $0) }.flatMap(TanninIconFrame.load).flatMap(TanninIconFrame.square)
        return TanninIconFrame.image(icon: program ?? cover, framed: framed)
    }
}
