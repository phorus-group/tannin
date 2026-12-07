import Foundation

enum IconFrame {
    static let key = "iconFrame"
    static let variable = "TANNIN_ICON_FRAME"

    static var isOn: Bool {
        UserDefaults.standard.object(forKey: key) as? Bool ?? true
    }

    static func apply() {
        setenv(variable, isOn ? "1" : "0", 1)
    }
}
