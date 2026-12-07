import Foundation

public struct GameFile: Decodable, Sendable {
    public enum Status: String, Decodable, Sendable {
        case community
        case verifiedLocal = "verified-local"
        case reportedUpstream = "reported-upstream"
        case blockedAnticheat = "blocked-anticheat"
        case blockedPublisher = "blocked-publisher"
    }

    public let id: String
    public let title: String
    public let status: Status
    public let steamAppID: Int?
    public let renderer: String?
    public let provenance: String
    public let notes: String?
    public let knownIssues: [KnownIssue]?

    enum CodingKeys: String, CodingKey {
        case id, title, status, renderer, provenance, notes, knownIssues
        case steamAppID = "steam_appid"
    }

    public var hasSource: Bool {
        !provenance.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

public struct AnticheatFile: Decodable, Sendable {
    public let source: String
    public let license: String
}
