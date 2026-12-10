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
    public static let installUpdatesKey = "SUAutomaticallyUpdate"
    public static let startAtLoginKey = "startAtLogin"

    public static let menuBarIconKey = "menuBarIcon"
    public static let dockIconKey = "dockIcon"
    public static let macAppsShownKey = "macAppsShown"
    public static let macAppOverridesKey = "macAppOverrides"

    public enum ActivationPolicy: Equatable, Sendable { case regular, accessory }

    public static func menuBarIcon(_ defaults: UserDefaults) -> Bool { defaults.bool(forKey: menuBarIconKey) }
    public static func dockIcon(_ defaults: UserDefaults) -> Bool { defaults.object(forKey: dockIconKey) as? Bool ?? true }
    public static func macAppsShown(_ defaults: UserDefaults) -> Bool { defaults.object(forKey: macAppsShownKey) as? Bool ?? true }
    public static func macAppOverrides(_ defaults: UserDefaults) -> [String: Bool] {
        defaults.dictionary(forKey: macAppOverridesKey) as? [String: Bool] ?? [:]
    }

    public static func showsDockIcon(menuBarIcon: Bool, dockSetting: Bool) -> Bool { !menuBarIcon || dockSetting }

    public static func activationPolicy(menuBarIcon: Bool, dockSetting: Bool, mainWindowOpen: Bool) -> ActivationPolicy {
        showsDockIcon(menuBarIcon: menuBarIcon, dockSetting: dockSetting) || mainWindowOpen ? .regular : .accessory
    }

    public static func quitsWithLastWindow(menuBarIcon: Bool) -> Bool { !menuBarIcon }

    public static func activationPolicy(menuBarIcon: Bool, dockSetting: Bool, mainWindowOpen: Bool, menuBarStart: Bool) -> ActivationPolicy {
        guard menuBarStart else { return activationPolicy(menuBarIcon: menuBarIcon, dockSetting: dockSetting, mainWindowOpen: mainWindowOpen) }
        return mainWindowOpen ? .regular : .accessory
    }

    public static func showsMenuBarIcon(setting: Bool, menuBarStart: Bool) -> Bool { setting || menuBarStart }

    public static func quitsWithLastWindow(menuBarIcon: Bool, menuBarStart: Bool) -> Bool {
        quitsWithLastWindow(menuBarIcon: showsMenuBarIcon(setting: menuBarIcon, menuBarStart: menuBarStart))
    }

    public static func startsAtLogin(_ defaults: UserDefaults) -> Bool { defaults.object(forKey: startAtLoginKey) as? Bool ?? true }
    public static func installsUpdates(_ defaults: UserDefaults) -> Bool { defaults.object(forKey: installUpdatesKey) as? Bool ?? true }

    public static var defaults: UserDefaults { defaults(bundleID: Bundle.main.bundleIdentifier) }

    public static func defaults(bundleID: String?, environment: [String: String] = ProcessInfo.processInfo.environment) -> UserDefaults {
        if bundleID == domain || bundleID?.hasPrefix(domain + ".") == true || environment["TANNIN_DEFAULTS"] != nil {
            return AppDefaults.standard
        }
        return UserDefaults(suiteName: domain) ?? AppDefaults.standard
    }

    public static var detailedLogs: Bool { defaults.bool(forKey: detailedLogsKey) }

    public static func wineDebug(detailed: Bool) -> String { detailed ? "warn+all,fixme+all,+loaddll,+seh" : "fixme-all" }

    public static func startsSteam(enabled: Bool, steamInstalled: Bool, steamRunning: Bool, setupOpen: Bool) -> Bool {
        enabled && steamInstalled && !steamRunning && !setupOpen
    }

    public static func startsSteam(enabled: Bool, steamInstalled: Bool, steamRunning: Bool, setupOpen: Bool, menuBarStart: Bool) -> Bool {
        !menuBarStart && startsSteam(enabled: enabled, steamInstalled: steamInstalled, steamRunning: steamRunning, setupOpen: setupOpen)
    }

    public static func quitsSteam(enabled: Bool, steamRunning: Bool) -> Bool { enabled && steamRunning }

    public static func gameListUpdateDue(enabled: Bool, last: Date?, now: Date = Date()) -> Bool {
        guard enabled else { return false }
        guard let last else { return true }
        return now.timeIntervalSince(last) >= 86_400
    }
}
