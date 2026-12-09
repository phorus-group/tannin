import Foundation

public struct SteamCoverArt: Sendable {
    public typealias Fetch = @Sendable (URL) async throws -> (Data, Int)

    public let directory: URL
    private let fetch: Fetch

    public init(paths: TanninPaths, fetch: @escaping Fetch = SteamCoverArt.urlSessionFetch) {
        directory = paths.home.appending(path: "covers", directoryHint: .isDirectory)
        self.fetch = fetch
    }

    public func cachedFile(appid: Int) -> URL { directory.appending(path: "\(appid).jpg") }

    public static func libraryURL(appid: Int) -> URL {
        URL(string: "https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/\(appid)/library_600x900.jpg")!
    }

    public static func storeItemsURL(appid: Int) -> URL {
        let input = #"{"ids":[{"appid":\#(appid)}],"context":{"language":"english","country_code":"US"},"data_request":{"include_assets":true}}"#
        var c = URLComponents(string: "https://api.steampowered.com/IStoreBrowseService/GetItems/v1")!
        c.queryItems = [URLQueryItem(name: "input_json", value: input)]
        return c.url!
    }

    public static func assetURL(storeItems data: Data) -> URL? {
        struct Reply: Decodable {
            struct Response: Decodable { let store_items: [Item]? }
            struct Item: Decodable { let assets: Assets? }
            struct Assets: Decodable { let asset_url_format: String?; let library_capsule: String?; let header: String? }
            let response: Response
        }
        guard let assets = (try? JSONDecoder().decode(Reply.self, from: data))?.response.store_items?.first?.assets,
              let format = assets.asset_url_format,
              let file = assets.library_capsule ?? assets.header else { return nil }
        return URL(string: "https://shared.akamai.steamstatic.com/store_item_assets/" + format.replacingOccurrences(of: "${FILENAME}", with: file))
    }

    static func isImage(_ data: Data) -> Bool {
        data.starts(with: [0xFF, 0xD8, 0xFF]) || data.starts(with: [0x89, 0x50, 0x4E, 0x47])
    }

    public func file(appid: Int) async -> URL? {
        let target = cachedFile(appid: appid)
        if FileManager.default.fileExists(atPath: target.path) { return target }
        var image = try? await fetch(Self.libraryURL(appid: appid))
        if image?.1 != 200 || !(image.map { Self.isImage($0.0) } ?? false) {
            guard let (items, status) = try? await fetch(Self.storeItemsURL(appid: appid)), status == 200,
                  let asset = Self.assetURL(storeItems: items) else { return nil }
            image = try? await fetch(asset)
        }
        guard let (data, status) = image, status == 200, Self.isImage(data) else { return nil }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: target, options: .atomic)
            return target
        } catch {
            return nil
        }
    }

    public static let urlSessionFetch: Fetch = { url in
        let (data, response) = try await URLSession.shared.data(from: url)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}
