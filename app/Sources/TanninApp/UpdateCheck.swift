import Foundation
import Sparkle

enum UpdateCheck {
    static let key = "lastCompletedUpdateCheck"

    static func record(error: Error?, at date: Date = Date(), defaults: UserDefaults = .standard) {
        if let error = error as NSError?, !(error.domain == "SUSparkleErrorDomain" && error.code == 1001) { return }
        defaults.set(date, forKey: key)
    }

    static func last(_ defaults: UserDefaults = .standard) -> Date? { defaults.object(forKey: key) as? Date }
}

final class UpdaterDelegate: NSObject, SPUUpdaterDelegate {
    func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        UpdateCheck.record(error: error)
    }
}
