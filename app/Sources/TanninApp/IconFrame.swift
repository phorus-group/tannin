import Foundation
import TanninKit

enum IconFrame {
    static let key = TanninIconFrame.settingKey

    static var isOn: Bool {
        TanninIconFrame.isOn(AppDefaults.standard)
    }

    static func apply(paths: TanninPaths) {
        TanninIconFrame.apply(isOn: isOn, home: paths.home)
    }
}
