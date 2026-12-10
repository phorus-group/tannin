import Foundation

@MainActor
enum AcceptanceDriver {
    private static var activity: NSObjectProtocol?

    static func start(_ model: AppModel) {
        guard let path = ProcessInfo.processInfo.environment["TANNIN_ACCEPTANCE_STATE"] else { return }
        let state = URL(fileURLWithPath: path)
        try? "started\n".write(to: state, atomically: true, encoding: .utf8)
        activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: "acceptance test")
        Task { @MainActor in
            var shown: (line: String, since: Date)?
            while true {
                try? await Task.sleep(for: .seconds(1))
                let page = model.setupPage
                let line = "\(page) \(model.enginePhase) \(model.steamStep)\n"
                let games = "games " + model.games.map { String($0.appid) }.joined(separator: " ") + "\n"
                try? (line + games).write(to: state, atomically: true, encoding: .utf8)
                if shown?.line != line { shown = (line, Date()) }
                guard let since = shown?.since, Date().timeIntervalSince(since) >= 10 else { continue }
                switch page {
                case .welcome: model.setupPage = .checks
                case .checks where model.checks().ok: model.startEngineInstall()
                case .engine where model.enginePhase == .done: model.setupPage = .steamOffer
                case .steamOffer: model.installSteam()
                default: break
                }
            }
        }
    }
}
