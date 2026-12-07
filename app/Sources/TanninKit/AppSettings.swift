import Foundation

public enum AppSettings {
    public static let domain = "app.tannin.Tannin"
    public static let minimumMacOS = 27
    public static let startSteamKey = "startSteam"
    public static let quitSteamKey = "quitSteam"
    public static let checkUpdatesKey = "SUEnableAutomaticChecks"
    public static let updateGameListKey = "updateGameList"
    public static let detailedLogsKey = "detailedLogs"
    public static let gameListCheckedKey = "gameListChecked"

    public static var defaults: UserDefaults {
        Bundle.main.bundleIdentifier == domain ? .standard : (UserDefaults(suiteName: domain) ?? .standard)
    }

    public static var detailedLogs: Bool { defaults.bool(forKey: detailedLogsKey) }

    public static func wineDebug(detailed: Bool) -> String { detailed ? "warn+all,fixme+all,+loaddll,+seh" : "fixme-all" }

    public static func startsSteam(enabled: Bool, steamInstalled: Bool, steamRunning: Bool, setupOpen: Bool) -> Bool {
        enabled && steamInstalled && !steamRunning && !setupOpen
    }

    public static func quitsSteam(enabled: Bool, steamRunning: Bool) -> Bool { enabled && steamRunning }

    public static func gameListUpdateDue(enabled: Bool, last: Date?, now: Date = Date()) -> Bool {
        guard enabled else { return false }
        guard let last else { return true }
        return now.timeIntervalSince(last) >= 86_400
    }
}
