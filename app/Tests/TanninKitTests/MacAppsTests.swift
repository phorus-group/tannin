import CoreGraphics
import ImageIO
import XCTest
@testable import TanninKit

final class MacAppsTests: XCTestCase {
    private var folder: URL!

    override func setUp() {
        folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/tannin-mac-apps-\(UUID().uuidString)/Applications/Tannin", directoryHint: .isDirectory)
    }

    override func tearDown() {
        try? MacApps.sync(wanted: [], framed: false, folder: folder)
        try? FileManager.default.removeItem(at: folder.deletingLastPathComponent().deletingLastPathComponent())
    }

    private func entry(_ id: String, _ title: String, link: String = "tannin://play/steam/1?t=a") -> MacApps.Entry {
        MacApps.Entry(libraryID: id, title: title, link: URL(string: link)!, program: nil, cover: nil)
    }

    func testAGameOrStoreFollowsTheDefaultUntilItsOwnSwitchIsSet() {
        XCTAssertTrue(MacApps.shown("steam:10", defaultOn: true, overrides: [:]))
        XCTAssertFalse(MacApps.shown("steam:10", defaultOn: false, overrides: [:]))
        XCTAssertTrue(MacApps.shown("steam:10", defaultOn: false, overrides: ["steam:10": true]))
        XCTAssertFalse(MacApps.shown("launcher:steam", defaultOn: true, overrides: ["launcher:steam": false]))
        XCTAssertTrue(MacApps.shown("steam:20", defaultOn: true, overrides: ["steam:10": false]))
    }

    func testTheFolderIsUnderTheTestHomeWhenOneIsSet() {
        XCTAssertEqual(MacApps.folder(environment: ["TANNIN_HOME": "/testhome"]).path, "/testhome/Applications/Tannin")
        XCTAssertEqual(MacApps.folder().path, ProcessInfo.processInfo.environment["TANNIN_HOME"]! + "/Applications/Tannin")
    }

    func testSyncLeavesAnotherAppOfTheSameNameAndKeepsTwoGamesOfOneName() throws {
        let other = folder.appending(path: "testgame.app/Contents", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        try "testdata".write(to: other.appending(path: "testfile"), atomically: true, encoding: .utf8)
        try MacApps.sync(wanted: [entry("steam:10", "testgame"), entry("steam:20", "testgame:")], framed: false, folder: folder)
        XCTAssertEqual(try String(contentsOf: other.appending(path: "testfile"), encoding: .utf8), "testdata")
        XCTAssertEqual(Set(MacApps.installed(in: folder).map(\.bundleID)), ["app.tannin.stub.steam-10", "app.tannin.stub.steam-20"])
        let again = try MacApps.sync(wanted: [entry("steam:10", "testgame"), entry("steam:20", "testgame:")], framed: false, folder: folder)
        XCTAssertEqual(again.written, [])
    }

    func testSyncWritesWantedAppsAndRemovesUninstalledAndRenamedOnes() throws {
        let steam = entry("launcher:steam", "Steam", link: "tannin://open/launcher/steam?t=a")
        let first = try MacApps.sync(wanted: [entry("steam:10", "testgame"), steam], framed: true, folder: folder)
        XCTAssertEqual(Set(first.written.map(\.lastPathComponent)), ["testgame.app", "Steam.app"])
        let apps = MacApps.installed(in: folder)
        XCTAssertEqual(Set(apps.map(\.bundleID)), ["app.tannin.stub.steam-10", "app.tannin.stub.launcher-steam"])
        let game = try XCTUnwrap(apps.first { $0.bundleID == "app.tannin.stub.steam-10" })
        XCTAssertEqual(game.link?.absoluteString, "tannin://play/steam/1?t=a")
        XCTAssertEqual(game.framed, true)

        let same = try MacApps.sync(wanted: [entry("steam:10", "testgame"), steam], framed: true, folder: folder)
        XCTAssertEqual(same.written, [])
        XCTAssertEqual(same.removed, [])

        let other = folder.appending(path: "Other.app/Contents", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)

        let renamed = try MacApps.sync(wanted: [entry("steam:10", "testgame two")], framed: true, folder: folder)
        XCTAssertEqual(renamed.written.map(\.lastPathComponent), ["testgame two.app"])
        XCTAssertEqual(Set(renamed.removed.map(\.lastPathComponent)), ["testgame.app", "Steam.app"])
        XCTAssertEqual(Set(try FileManager.default.contentsOfDirectory(atPath: folder.path)), ["testgame two.app", "Other.app"])

        let plain = try MacApps.sync(wanted: [entry("steam:10", "testgame two")], framed: false, folder: folder)
        XCTAssertEqual(plain.written.map(\.lastPathComponent), ["testgame two.app"])
        XCTAssertEqual(MacApps.installed(in: folder).first?.framed, false)

        let none = try MacApps.sync(wanted: [], framed: false, folder: folder)
        XCTAssertEqual(none.removed.map(\.lastPathComponent), ["testgame two.app"])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path), ["Other.app"])
    }

    func testAnAppGetsAnIconWithTheTanninFrameOnlyWhenTheFrameIsOn() throws {
        let icon = try XCTUnwrap(solidImage(red: 0, green: 0, blue: 255))
        let framed = try XCTUnwrap(TanninIconFrame.image(icon: icon, framed: true))
        let plain = try XCTUnwrap(TanninIconFrame.image(icon: icon, framed: false))
        XCTAssertEqual(pixel(framed, x: 20, y: 20).a, 0)
        let ring = pixel(framed, x: 512, y: 112)
        XCTAssertGreaterThan(ring.r, ring.b)
        XCTAssertGreaterThan(ring.r, 60)
        let middle = pixel(framed, x: 512, y: 512)
        XCTAssertGreaterThan(middle.b, 200)
        XCTAssertLessThan(middle.r, 40)
        XCTAssertGreaterThan(pixel(plain, x: 20, y: 20).b, 200)

        let wanted = MacApps.Entry(libraryID: "steam:10", title: "testgame", link: URL(string: "tannin://play/steam/10?t=a")!,
                                   program: nil, cover: try pngFile(icon))
        try MacApps.sync(wanted: [wanted], framed: true, folder: folder)
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appending(path: "testgame.app/Contents/Resources/icon.icns").path))
    }

    func testWineGetsTheFrameAsTwoImagesAroundTheInsetIcon() throws {
        let env = try TanninIconFrame.wineEnvironment(writingTo: folder)
        let underlay = try XCTUnwrap(env["WINE_ICON_UNDERLAY"].flatMap { try? Data(contentsOf: URL(fileURLWithPath: $0)) }
            .flatMap(TanninIconFrame.load))
        let overlay = try XCTUnwrap(env["WINE_ICON_OVERLAY"].flatMap { try? Data(contentsOf: URL(fileURLWithPath: $0)) }
            .flatMap(TanninIconFrame.load))
        let inset = try XCTUnwrap(env["WINE_ICON_INSET"].flatMap(Double.init))
        XCTAssertEqual(Set(env.keys), Set(TanninIconFrame.wineVariables))
        XCTAssertEqual([underlay.width, underlay.height, overlay.width, overlay.height], [1024, 1024, 1024, 1024])

        let ring = pixel(underlay, x: 512, y: 112)
        XCTAssertGreaterThan(ring.r, ring.b)
        XCTAssertLessThan(pixel(underlay, x: 512, y: 512).r, 40, "the well behind the icon is dark")
        XCTAssertEqual(pixel(overlay, x: 512, y: 512).a, 0, "the overlay leaves the icon visible")
        XCTAssertEqual(pixel(overlay, x: 512, y: 112).a, 255, "the overlay draws the ring again over the icon's corners")
        XCTAssertEqual(pixel(overlay, x: 821, y: 822).a, 255, "the overlay has the badge")

        let icon = try XCTUnwrap(solidImage(red: 0, green: 0, blue: 255))
        let framed = try XCTUnwrap(TanninIconFrame.image(icon: icon, framed: true))
        let ctx = try XCTUnwrap(CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let side = 1024 * (1 - 2 * inset)
        ctx.draw(underlay, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        ctx.draw(icon, in: CGRect(x: 1024 * inset, y: 1024 * inset, width: side, height: side))
        ctx.draw(overlay, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        let wine = try XCTUnwrap(ctx.makeImage())
        for (x, y) in [(20, 20), (512, 112), (512, 512), (200, 200), (821, 822), (160, 512)] {
            let a = pixel(framed, x: x, y: y), b = pixel(wine, x: x, y: y)
            XCTAssertLessThanOrEqual(abs(a.r - b.r) + abs(a.g - b.g) + abs(a.b - b.b) + abs(a.a - b.a), 8,
                                     "Wine's drawing matches the frame of the apps in Applications at \(x),\(y)")
        }
    }

    private func solidImage(red: Int, green: Int, blue: Int) -> CGImage? {
        let ctx = CGContext(data: nil, width: 256, height: 256, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        ctx?.setFillColor(CGColor(srgbRed: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1))
        ctx?.fill(CGRect(x: 0, y: 0, width: 256, height: 256))
        return ctx?.makeImage()
    }

    private func pngFile(_ image: CGImage) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.deletingLastPathComponent().appending(path: "cover.png")
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(dest, image, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        return url
    }

    private func pixel(_ image: CGImage, x: Int, y: Int) -> (r: Int, g: Int, b: Int, a: Int) {
        var data = [UInt8](repeating: 0, count: 4)
        let ctx = CGContext(data: &data, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
        let a = Int(data[3])
        func un(_ v: UInt8) -> Int { a == 0 ? 0 : min(255, Int(v) * 255 / a) }
        return (un(data[0]), un(data[1]), un(data[2]), a)
    }
}

final class MenuBarModeTests: XCTestCase {
    func testTheDockIconHidesOnlyWithTheMenuBarIconShown() {
        XCTAssertTrue(AppSettings.showsDockIcon(menuBarIcon: false, dockSetting: false))
        XCTAssertTrue(AppSettings.showsDockIcon(menuBarIcon: true, dockSetting: true))
        XCTAssertFalse(AppSettings.showsDockIcon(menuBarIcon: true, dockSetting: false))
    }

    func testAnOpenWindowBringsBackTheMenusAndTheAppSwitcher() {
        XCTAssertEqual(AppSettings.activationPolicy(menuBarIcon: true, dockSetting: false, mainWindowOpen: false), .accessory)
        XCTAssertEqual(AppSettings.activationPolicy(menuBarIcon: true, dockSetting: false, mainWindowOpen: true), .regular)
        XCTAssertEqual(AppSettings.activationPolicy(menuBarIcon: true, dockSetting: true, mainWindowOpen: false), .regular)
        XCTAssertEqual(AppSettings.activationPolicy(menuBarIcon: false, dockSetting: false, mainWindowOpen: false), .regular)
    }

    func testClosingTheWindowQuitsOnlyWithoutTheMenuBarIcon() {
        XCTAssertTrue(AppSettings.quitsWithLastWindow(menuBarIcon: false))
        XCTAssertFalse(AppSettings.quitsWithLastWindow(menuBarIcon: true))
    }

    func testTheMenuBarIconIsOffAndTheDockIconOnByDefault() {
        let defaults = UserDefaults(suiteName: "\(ProcessInfo.processInfo.environment["TANNIN_DEFAULTS"]!)-tannin-menubar-\(UUID().uuidString)")!
        XCTAssertFalse(AppSettings.menuBarIcon(defaults))
        XCTAssertTrue(AppSettings.dockIcon(defaults))
        XCTAssertTrue(AppSettings.macAppsShown(defaults))
        XCTAssertEqual(AppSettings.macAppOverrides(defaults), [:])
    }
}
