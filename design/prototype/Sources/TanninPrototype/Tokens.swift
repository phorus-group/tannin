import AppKit
import SwiftUI

struct ColorToken {
    let name: String
    let use: String
    let light: UInt32
    let dark: UInt32

    var nsColor: NSColor {
        NSColor(name: NSColor.Name(name)) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        }
    }

    var color: Color { Color(nsColor: nsColor) }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

enum Palette {
    static let accent = ColorToken(name: "accent", use: "Links, selection, focus ring, the icon of the selected sidebar row", light: 0x7A2E3A, dark: 0xF0A3AC)
    static let accentFill = ColorToken(name: "accentFill", use: "Fill of the primary button", light: 0x7A2E3A, dark: 0x9E3B4A)
    static let onAccent = ColorToken(name: "onAccent", use: "Text and symbols on accentFill", light: 0xFFFFFF, dark: 0xFFFFFF)
    static let surface = ColorToken(name: "surface", use: "Window content background", light: 0xF6F5F4, dark: 0x1C1B1C)
    static let surfaceRaised = ColorToken(name: "surfaceRaised", use: "Cards, sheets, the log view", light: 0xFFFFFF, dark: 0x2A2829)
    static let sidebar = ColorToken(name: "sidebar", use: "Sidebar background", light: 0xEDEBEA, dark: 0x242223)
    static let separator = ColorToken(name: "separator", use: "Card borders and dividers", light: 0xDAD6D4, dark: 0x3D3A3B)
    static let textPrimary = ColorToken(name: "textPrimary", use: "Titles and body text", light: 0x1D1B1C, dark: 0xF2F0F0)
    static let textSecondary = ColorToken(name: "textSecondary", use: "Second lines, captions, hints", light: 0x5E5759, dark: 0xB4ADAF)
    static let statusWorks = ColorToken(name: "statusWorks", use: "Works", light: 0x1B6E31, dark: 0x6FD58A)
    static let statusIssues = ColorToken(name: "statusIssues", use: "Works with problems", light: 0x7F5300, dark: 0xF2BE5C)
    static let statusFails = ColorToken(name: "statusFails", use: "Does not run, not supported, errors", light: 0xA8261E, dark: 0xFF8A80)
    static let statusUntested = ColorToken(name: "statusUntested", use: "Not tested yet", light: 0x585D63, dark: 0xAEB3BA)
    static let statusInfo = ColorToken(name: "statusInfo", use: "Running, downloading, information banners", light: 0x1F5FA8, dark: 0x8CBDF5)

    static let all: [ColorToken] = [accent, accentFill, onAccent, surface, surfaceRaised, sidebar, separator, textPrimary, textSecondary, statusWorks, statusIssues, statusFails, statusUntested, statusInfo]

    static let contrastPairs: [(ColorToken, ColorToken)] = [
        (textPrimary, surface), (textPrimary, surfaceRaised), (textPrimary, sidebar),
        (textSecondary, surface), (textSecondary, surfaceRaised), (textSecondary, sidebar),
        (accent, surface), (accent, surfaceRaised), (accent, sidebar), (onAccent, accentFill),
        (statusWorks, surfaceRaised), (statusIssues, surfaceRaised), (statusFails, surfaceRaised),
        (statusUntested, surfaceRaised), (statusInfo, surfaceRaised),
        (statusWorks, surface), (statusIssues, surface), (statusFails, surface), (statusUntested, surface), (statusInfo, surface),
    ]
}

enum Space {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    static let xxxl: CGFloat = 48

    static let all: [(String, CGFloat, String)] = [
        ("xxs", xxs, "Between a badge symbol and its text"),
        ("xs", xs, "Between a title and its second line"),
        ("s", s, "Between controls in a row, inside badges"),
        ("m", m, "Between rows of a card"),
        ("l", l, "Card padding, between cards, between columns of the games grid"),
        ("xl", xl, "Content margin of the window, between sections, between rows of the games grid"),
        ("xxl", xxl, "Above a page title, empty state margins"),
        ("xxxl", xxxl, "Top margin of setup pages"),
    ]
}

enum Radius {
    static let s: CGFloat = 4
    static let m: CGFloat = 8
    static let l: CGFloat = 12
    static let field: CGFloat = 6
    static let pill: CGFloat = 999

    static let all: [(String, CGFloat, String)] = [
        ("s", s, "Progress bars, small tags"),
        ("m", m, "Buttons, covers in lists"),
        ("field", field, "Text fields and pop-up menus"),
        ("l", l, "Cards, covers in the grid, sheets"),
        ("pill", pill, "Status badges, filter chips"),
    ]
}

enum Stroke {
    static let hairline: CGFloat = 1
    static let focus: CGFloat = 3

    static let all: [(String, CGFloat, String)] = [
        ("hairline", hairline, "Card borders, dividers"),
        ("focus", focus, "Keyboard focus ring around covers and cards"),
    ]
}

enum Size {
    static let windowMin = CGSize(width: 900, height: 600)
    static let windowDefault = CGSize(width: 1100, height: 720)
    static let setupWindow = CGSize(width: 640, height: 520)
    static let sidebarWidth: CGFloat = 220
    static let coverWidth: CGFloat = 150
    static let coverHeight: CGFloat = 225
    static let heroCover = CGSize(width: 180, height: 270)
    static let iconSmall: CGFloat = 16
    static let iconMedium: CGFloat = 24
    static let iconLarge: CGFloat = 48
    static let appIconSetup: CGFloat = 96
    static let buttonHeight: CGFloat = 28
    static let buttonHeightLarge: CGFloat = 36
    static let progressHeight: CGFloat = 6
    static let sheetWidth: CGFloat = 560
    static let sheetWidthWide: CGFloat = 600
    static let sheetWidthLog: CGFloat = 720
    static let sheetWidthSmall: CGFloat = 420
    static let sheetListHeight: CGFloat = 360
    static let labelColumn: CGFloat = 150
    static let sideColumn: CGFloat = 300
    static let inlineProgress: CGFloat = 320
    static let searchField: CGFloat = 220
    static let toolbarHeight: CGFloat = 50
    static let fieldHeight: CGFloat = 22
    static let stepMarker: CGFloat = 24
    static let statusDot: CGFloat = 6
    static let listCover = CGSize(width: 40, height: 60)
    static let logHeight: CGFloat = 220
    static let alertWidth: CGFloat = 300
    static let tourCard: CGFloat = 320
    static let chartHeight: CGFloat = 160
    static let helpWidth: CGFloat = 280

    static let all: [(String, String, String)] = [
        ("windowMin", "900 x 600", "Smallest main window"),
        ("windowDefault", "1100 x 720", "Main window at first start"),
        ("setupWindow", "640 x 520", "Setup window, not resizable"),
        ("sidebarWidth", "220", "Sidebar width"),
        ("coverWidth x coverHeight", "150 x 225", "Cover in the games grid, 2:3 as Steam's library art"),
        ("heroCover", "180 x 270", "Cover on the game page"),
        ("iconSmall", "16", "Symbols inside rows and badges"),
        ("iconMedium", "24", "Symbols in banners and cards"),
        ("iconLarge", "48", "Symbols in empty states"),
        ("appIconSetup", "96", "App icon on setup pages"),
        ("buttonHeight", "28", "Regular button"),
        ("buttonHeightLarge", "36", "Primary button of a page, such as Play"),
        ("progressHeight", "6", "Progress bar"),
        ("sheetWidth", "560", "Sheets"),
        ("sheetWidthWide", "600", "Add game sheet"),
        ("sheetWidthLog", "720", "Log sheet"),
        ("sheetWidthSmall", "420", "New bottle sheet"),
        ("sheetListHeight", "360", "Smallest height of the list in a details sheet"),
        ("labelColumn", "150", "Label column of a label and value row"),
        ("sideColumn", "300", "Details card beside the cards of the game page"),
        ("inlineProgress", "320", "Progress bar inside a page or banner"),
        ("searchField", "220", "Search field in the toolbar"),
        ("toolbarHeight", "50", "Toolbar of the main window"),
        ("fieldHeight", "22", "Text fields and pop-up menus"),
        ("stepMarker", "24", "Numbered circle of a step list"),
        ("statusDot", "6", "Running dot in the sidebar"),
        ("listCover", "40 x 60", "Cover in a list row of Add game"),
        ("logHeight", "220", "Visible part of the log in the log sheet"),
        ("alertWidth", "300", "Delete bottle alert"),
        ("tourCard", "320", "Card of a quick tour step"),
        ("chartHeight", "160", "Frame rate chart in the calibration sheet"),
        ("helpWidth", "280", "Widest text of a help popover"),
    ]
}

enum TypeStyle {
    static let all: [(String, Font, String, String)] = [
        ("largeTitle", .largeTitle.weight(.bold), "SF Pro 26 bold", "Game name on the game page, setup page titles"),
        ("title", .title2.weight(.semibold), "SF Pro 17 semibold", "Page titles in the main window"),
        ("headline", .headline, "SF Pro 13 semibold", "Card titles, cover titles, section headers"),
        ("body", .body, "SF Pro 13 regular", "All running text"),
        ("callout", .callout, "SF Pro 12 regular", "Second lines, status text in cards"),
        ("caption", .caption, "SF Pro 10 regular", "Dates, sizes, the version line"),
        ("mono", .system(.callout, design: .monospaced), "SF Mono 12 regular", "Log text, paths, versions"),
        ("bannerSymbol", .title3, "SF Pro 15 regular", "Symbols of banners and settings panes"),
        ("rowSymbol", .system(size: 16), "SF Pro 16 regular", "Symbols of sidebar rows and check rows"),
    ]

    static let largeTitle = Font.largeTitle.weight(.bold)
    static let title = Font.title2.weight(.semibold)
    static let headline = Font.headline
    static let body = Font.body
    static let callout = Font.callout
    static let caption = Font.caption
    static let mono = Font.system(.callout, design: .monospaced)
    static let bannerSymbol = Font.title3
    static let rowSymbol = Font.system(size: Size.iconSmall)
}

enum Motion {
    static let fast = 0.12
    static let standard = 0.2
    static let slow = 0.35

    static let all: [(String, Double, String)] = [
        ("fast", fast, "Hover and press on covers and buttons"),
        ("standard", standard, "Badge and banner changes, a step of setup sliding in"),
        ("slow", slow, "A sheet with a progress page, the setup done check mark"),
    ]

    static func animation(_ duration: Double, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: duration)
    }
}
