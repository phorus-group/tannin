import Foundation

public struct Problem: Sendable, CustomStringConvertible {
    public let path: String
    public let message: String
    public var description: String { "\(path): \(message)" }
}

public struct Checker {
    public let root: URL

    public init(root: URL) {
        self.root = root.standardizedFileURL
    }

    public func check() throws -> (files: Int, problems: [Problem]) {
        let paths = try relativePaths()
        let problems = paths.flatMap { check(relativePath: $0) }
        return (paths.count, problems)
    }

    func relativePaths() throws -> [String] {
        guard let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]) else {
            throw CocoaError(.fileReadNoSuchFile)
        }
        var paths: [String] = []
        for case let url as URL in walker {
            guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { continue }
            let path = url.standardizedFileURL.path
            paths.append(String(path.dropFirst(root.path.count + 1)))
        }
        return paths.sorted()
    }

    func check(relativePath path: String) -> [Problem] {
        let parts = path.split(separator: "/").map(String.init)
        if parts.contains("derived") {
            return [Problem(path: path, message: "comes from db/derived of highball-db, which is ODbL")]
        }
        let url = root.appending(path: path)
        let stem = url.deletingPathExtension().lastPathComponent
        do {
            switch url.pathExtension {
            case "json":
                let data = try Data(contentsOf: url)
                _ = try JSONSerialization.jsonObject(with: data)
                return try checkKind(path: path, parts: parts, stem: stem, data: data)
            case "jsonl":
                let text = try String(contentsOf: url, encoding: .utf8)
                for (index, line) in text.split(separator: "\n").enumerated() where !line.isEmpty {
                    do {
                        _ = try JSONSerialization.jsonObject(with: Data(line.utf8))
                    } catch {
                        return [Problem(path: path, message: "line \(index + 1) is not JSON")]
                    }
                }
                return []
            default:
                return []
            }
        } catch let error as DecodingError {
            return [Problem(path: path, message: describe(error))]
        } catch {
            return [Problem(path: path, message: "is not JSON: \(error.localizedDescription)")]
        }
    }

    func checkKind(path: String, parts: [String], stem: String, data: Data) throws -> [Problem] {
        let decoder = JSONDecoder()
        switch parts.first {
        case "recipes":
            let recipe = try decoder.decode(Recipe.self, from: data)
            var problems: [Problem] = []
            if recipe.id != stem { problems.append(Problem(path: path, message: "id '\(recipe.id)' is not the file name")) }
            if !recipe.hasSource { problems.append(Problem(path: path, message: "has no source, neither lastVerified nor provenance")) }
            return problems
        case "games":
            let game = try decoder.decode(GameFile.self, from: data)
            var problems: [Problem] = []
            if game.id != stem { problems.append(Problem(path: path, message: "id '\(game.id)' is not the file name")) }
            if !game.hasSource { problems.append(Problem(path: path, message: "has no source, provenance is empty")) }
            return problems
        case "anticheat":
            _ = try decoder.decode(AnticheatFile.self, from: data)
            return []
        default:
            return []
        }
    }

    func describe(_ error: DecodingError) -> String {
        switch error {
        case let .keyNotFound(key, context):
            return context.debugDescription.hasPrefix("a '") ? context.debugDescription : "misses '\(key.stringValue)'"
        case let .typeMismatch(_, context), let .valueNotFound(_, context), let .dataCorrupted(context):
            let at = context.codingPath.map(\.stringValue).joined(separator: ".")
            return at.isEmpty ? context.debugDescription : "\(at): \(context.debugDescription)"
        @unknown default:
            return "does not match the format"
        }
    }
}
