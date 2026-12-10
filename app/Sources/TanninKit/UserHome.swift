import Foundation

public enum UserHome {
    public static var url: URL {
        url(environment: ProcessInfo.processInfo.environment)
    }

    public static func url(environment: [String: String]) -> URL {
        if let home = environment["TANNIN_HOME"] { return URL(fileURLWithPath: home, isDirectory: true) }
        precondition(!TestProcess.isRunning, "A test reached the real home folder. Tests run with TANNIN_HOME set.")
        return FileManager.default.homeDirectoryForCurrentUser
    }
}

public enum AppDefaults {
    nonisolated(unsafe) public static let standard: UserDefaults = {
        if let path = ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"], let suite = UserDefaults(suiteName: path) {
            return suite
        }
        precondition(!TestProcess.isRunning, "A test reached UserDefaults.standard. Tests run with TANNIN_DEFAULTS set.")
        return .standard
    }()
}

enum TestProcess {
    static var isRunning: Bool { NSClassFromString("XCTestCase") != nil }
}
