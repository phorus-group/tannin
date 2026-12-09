import Foundation

public struct Recipe: Decodable, Sendable {
    public enum Kind: String, Decodable, Sendable { case launcher, game, tweak }

    public let id: String
    public let kind: Kind
    public let title: String
    public let renderer: String?
    public let steps: [Step]
    public let knownIssues: [KnownIssue]?
    public let lastVerified: Verification?
    public let provenance: String?

    public var hasSource: Bool {
        lastVerified != nil || !(provenance ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

public struct Step: Decodable, Sendable {
    public static let requiredKeys: [String: [String]] = [
        "installer": ["url"],
        "registry": ["key", "name"],
        "winetricks": ["verbs"],
        "environment": ["name", "value"],
        "renderer": ["renderer"],
        "sync": ["sync"],
        "winver": ["winver"],
        "file": ["path", "contents"],
        "copy": ["from", "to"],
        "pin": ["pin"],
        "note": ["text"],
        "dlloverride": ["value"],
        "framecap": ["value"],
        "dxvkconfig": ["exe", "options"],
    ]

    public let type: String

    private enum SyncMode: String, Decodable { case none, esync, msync }

    private struct Key: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        type = try container.decode(String.self, forKey: Key(stringValue: "type"))
        guard let required = Self.requiredKeys[type] else {
            throw DecodingError.dataCorruptedError(
                forKey: Key(stringValue: "type"), in: container, debugDescription: "unknown step type '\(type)'")
        }
        for name in required where !container.contains(Key(stringValue: name)) {
            throw DecodingError.keyNotFound(
                Key(stringValue: name),
                .init(codingPath: container.codingPath, debugDescription: "a '\(type)' step needs '\(name)'"))
        }
        if type == "pin" {
            let pin = try container.nestedContainer(keyedBy: Key.self, forKey: Key(stringValue: "pin"))
            _ = try pin.decodeIfPresent([String: SyncMode].self, forKey: Key(stringValue: "launcherSyncOverrides"))
        }
    }
}

public struct KnownIssue: Decodable, Sendable {
    public let symptom: String
    public let cause: String?
    public let fix: String?
}

public struct Verification: Decodable, Sendable {
    public let date: String
    public let engine: String?
    public let macos: String?
    public let chip: String?
}
