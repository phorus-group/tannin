import Foundation

public enum GameListUpdate {
    public static func directory(paths: TanninPaths) -> URL { paths.home.appending(path: "compat-data") }

    public static func gamesDirectory(paths: TanninPaths) -> URL? {
        let games = directory(paths: paths).appending(path: "games")
        return FileManager.default.fileExists(atPath: games.path) ? games : nil
    }

    public static func archiveURL(release: Data) -> URL? {
        struct Release: Decodable {
            struct Asset: Decodable { let name: String; let browser_download_url: URL }
            let assets: [Asset]
        }
        let assets = (try? JSONDecoder().decode(Release.self, from: release))?.assets ?? []
        return assets.first { $0.name.hasPrefix("compat-data-") && $0.name.hasSuffix(".tar.xz") }?.browser_download_url
    }

    public static func update(paths: TanninPaths, repo: String = reportRepo) async throws {
        let api = URL(string: "https://api.github.com/repos/\(repo)/releases/latest")!
        let (release, _) = try await URLSession.shared.data(from: api)
        guard let url = archiveURL(release: release) else { throw TanninError.missing("compat-data archive in the latest release") }
        let (download, _) = try await URLSession.shared.download(from: url)
        let staging = paths.home.appending(path: "compat-data.new")
        try? FileManager.default.removeItem(at: staging)
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: download) }
        try Shell.capture("/usr/bin/tar", ["-xJf", download.path, "-C", staging.path])
        guard FileManager.default.fileExists(atPath: staging.appending(path: "games").path) else {
            try? FileManager.default.removeItem(at: staging)
            throw TanninError.invalid("the compat-data archive does not contain a games folder")
        }
        let target = directory(paths: paths)
        try? FileManager.default.removeItem(at: target)
        try FileManager.default.moveItem(at: staging, to: target)
    }
}
