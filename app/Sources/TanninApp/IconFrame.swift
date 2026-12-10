import Foundation
import TanninKit

enum IconFrame {
    static let key = "iconFrame"

    static var isOn: Bool {
        AppDefaults.standard.object(forKey: key) as? Bool ?? true
    }

    static func apply(paths: TanninPaths) {
        let env = isOn ? (try? TanninIconFrame.wineEnvironment(writingTo: paths.home.appending(path: "icon-frame"))) ?? [:] : [:]
        for variable in TanninIconFrame.wineVariables {
            if let value = env[variable] { setenv(variable, value, 1) } else { unsetenv(variable) }
        }
    }
}
