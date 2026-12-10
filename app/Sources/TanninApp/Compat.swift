import SwiftUI

enum Compat {
    case works, issues, fails, untested, notSupported

    var label: String {
        switch self {
        case .works: T("status.works")
        case .issues: T("status.issues")
        case .fails: T("status.fails")
        case .untested: T("status.untested")
        case .notSupported: T("status.notSupported")
        }
    }

    var help: String {
        switch self {
        case .works: T("status.works.help")
        case .issues: T("status.issues.help")
        case .fails: T("status.fails.help")
        case .untested: T("status.untested.help")
        case .notSupported: T("status.notSupported.help")
        }
    }

    var symbol: String {
        switch self {
        case .works: "checkmark.circle.fill"
        case .issues: "exclamationmark.circle.fill"
        case .fails: "xmark.circle.fill"
        case .untested: "questionmark.circle.fill"
        case .notSupported: "nosign"
        }
    }

    var tint: Color {
        switch self {
        case .works: Palette.statusWorks.color
        case .issues: Palette.statusIssues.color
        case .fails, .notSupported: Palette.statusFails.color
        case .untested: Palette.statusUntested.color
        }
    }
}

