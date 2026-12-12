import Foundation

public enum SteamSeed {
    public static let leftOut: Set<String> = ["steamapps", "userdata", "config", "logs", "htmlcache", "appcache", "depotcache", "dumps"]

    public static func copyClient(from first: URL, to second: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: second, withIntermediateDirectories: true)
        for name in try fm.contentsOfDirectory(atPath: first.path) where !leftOut.contains(name.lowercased()) {
            let target = second.appending(path: name)
            try? fm.removeItem(at: target)
            try fm.copyItem(at: first.appending(path: name), to: target)
        }
    }

    public static func recipeWithoutInstaller(_ recipe: Recipe) -> Recipe {
        var copy = recipe
        copy.steps = recipe.steps.filter { if case .installer = $0 { return false } else { return true } }
        return copy
    }
}
