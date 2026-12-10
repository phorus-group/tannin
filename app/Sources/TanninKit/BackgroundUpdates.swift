import Foundation

public enum LoginItemStatus: Sendable { case enabled, requiresApproval, notRegistered, notFound }

public protocol LoginItemService: AnyObject {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
}

public enum LoginItem {
    static let setUpKey = "loginItemSetUp"

    public static func setUpOnFirstRun(defaults: UserDefaults, service: LoginItemService) {
        guard !defaults.bool(forKey: setUpKey) else { return }
        defaults.set(true, forKey: setUpKey)
        if AppSettings.startsAtLogin(defaults), service.status != .enabled { try? service.register() }
    }

    public static func isOn(_ service: LoginItemService) -> Bool { service.status == .enabled }

    public static func set(_ on: Bool, defaults: UserDefaults, service: LoginItemService) throws {
        defaults.set(true, forKey: setUpKey)
        defaults.set(on, forKey: AppSettings.startAtLoginKey)
        if on { try service.register() } else if service.status != .notRegistered { try service.unregister() }
    }
}

public enum LaunchMode {
    static let relaunchKey = "relaunchInMenuBar"
    static let relaunchMarkLife: TimeInterval = 600

    public static func menuBarOnly(launchedAsLoginItem: Bool, relaunchMark: Date?, now: Date = Date()) -> Bool {
        if launchedAsLoginItem { return true }
        guard let relaunchMark else { return false }
        return now.timeIntervalSince(relaunchMark) < relaunchMarkLife
    }

    public static func relaunchMark(_ defaults: UserDefaults) -> Date? { defaults.object(forKey: relaunchKey) as? Date }

    public static func takeRelaunchMark(_ defaults: UserDefaults) -> Date? {
        let mark = relaunchMark(defaults)
        defaults.removeObject(forKey: relaunchKey)
        return mark
    }

    static func markRelaunch(menuBarOnly: Bool, defaults: UserDefaults, now: Date = Date()) {
        if menuBarOnly { defaults.set(now, forKey: relaunchKey) } else { defaults.removeObject(forKey: relaunchKey) }
    }
}

@MainActor
public final class QuietInstall {
    private let defaults: UserDefaults
    private let gameRunning: () -> Bool
    private let menuBarOnly: () -> Bool
    private let poll: TimeInterval
    private var pending: (() -> Void)?
    private var timer: Timer?

    public init(defaults: UserDefaults, gameRunning: @escaping () -> Bool, menuBarOnly: @escaping () -> Bool, poll: TimeInterval = 10) {
        self.defaults = defaults
        self.gameRunning = gameRunning
        self.menuBarOnly = menuBarOnly
        self.poll = poll
    }

    @discardableResult
    public func updateReady(_ install: @escaping () -> Void) -> Bool {
        pending = install
        check()
        return true
    }

    public func postponeRelaunch(_ relaunch: @escaping () -> Void) -> Bool {
        guard gameRunning() else {
            LaunchMode.markRelaunch(menuBarOnly: menuBarOnly(), defaults: defaults)
            return false
        }
        pending = relaunch
        startTimer()
        return true
    }

    public func check() {
        guard let install = pending else { return }
        guard !gameRunning() else { return startTimer() }
        pending = nil
        timer?.invalidate()
        timer = nil
        LaunchMode.markRelaunch(menuBarOnly: menuBarOnly(), defaults: defaults)
        install()
    }

    private func startTimer() {
        guard timer == nil, poll > 0 else { return }
        timer = Timer.scheduledTimer(withTimeInterval: poll, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
    }

    public nonisolated static func gameRunning(inPrefixes prefixes: [URL]) -> Bool {
        ProcessTable.matchingProcesses(in: prefixes) { _ in true }.values.joined().contains { process in
            guard let cwd = ProcessTable.workingDirectory(of: process.pid) else { return false }
            return cwd.range(of: "/steamapps/common/", options: .caseInsensitive) != nil
        }
    }
}
