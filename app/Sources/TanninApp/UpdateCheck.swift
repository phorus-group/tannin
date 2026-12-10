import Foundation
import Sparkle
import TanninKit

enum UpdateCheck {
    static let key = "lastCompletedUpdateCheck"

    static func record(error: Error?, at date: Date = Date(), defaults: UserDefaults = AppDefaults.standard) {
        if let error = error as NSError?, !(error.domain == "SUSparkleErrorDomain" && error.code == 1001) { return }
        defaults.set(date, forKey: key)
    }

    static func last(_ defaults: UserDefaults = AppDefaults.standard) -> Date? { defaults.object(forKey: key) as? Date }
}

final class UpdaterDelegate: NSObject, SPUUpdaterDelegate {
    var gameRunning: (() -> Bool)?
    var installing: (() -> Void)?
    private lazy var quiet = MainActor.assumeIsolated {
        QuietInstall(defaults: AppDefaults.standard, gameRunning: { [weak self] in self?.gameRunning?() ?? false },
                     menuBarOnly: { !WindowPolicy.windowOpen() })
    }

    func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        UpdateCheck.record(error: error)
    }

    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem, immediateInstallationBlock immediateInstallHandler: @escaping () -> Void) -> Bool {
        MainActor.assumeIsolated {
            quiet.updateReady { [weak self] in
                self?.installing?()
                immediateInstallHandler()
            }
        }
    }

    func updater(_ updater: SPUUpdater, shouldPostponeRelaunchForUpdate item: SUAppcastItem, untilInvokingBlock installHandler: @escaping () -> Void) -> Bool {
        MainActor.assumeIsolated {
            installing?()
            return quiet.postponeRelaunch { [weak self] in
                self?.installing?()
                installHandler()
            }
        }
    }
}
