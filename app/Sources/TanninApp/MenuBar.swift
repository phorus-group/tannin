import AppKit
import ServiceManagement
import SwiftUI
import TanninKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static weak var current: AppDelegate?
    lazy var model = AppModel()

    override init() {
        super.init()
        Self.current = self
    }
    private var observers: [NSObjectProtocol] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let center = NotificationCenter.default
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.willCloseNotification, NSWindow.didMiniaturizeNotification,
                     UserDefaults.didChangeNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { note in
                let closing = name == NSWindow.willCloseNotification ? note.object as? NSWindow : nil
                MainActor.assumeIsolated { WindowPolicy.update(closing: closing) }
            })
        }
        let event = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = event?.eventID == kAEOpenApplication
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        let menuBarOnly = LaunchMode.menuBarOnly(launchedAsLoginItem: atLogin, relaunchMark: LaunchMode.takeRelaunchMark(AppDefaults.standard))
        LoginItem.setUpOnFirstRun(defaults: AppDefaults.standard, service: MainAppLoginItem.shared)
        TanninApp.updaterDelegate.gameRunning = { [weak self] in self?.model.gameRunningForUpdate() ?? false }
        TanninApp.updaterDelegate.installing = { [weak self] in self?.model.installingUpdate = true }
        model.launched(menuBarStart: menuBarOnly)
        if menuBarOnly {
            NSApp.setActivationPolicy(.accessory)
            for window in NSApp.windows where window.styleMask.contains(.titled) { window.close() }
        }
        WindowPolicy.update()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        AppSettings.quitsWithLastWindow(menuBarIcon: AppSettings.menuBarIcon(AppDefaults.standard), menuBarStart: model.menuBarStart)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { model.showMainWindow() }
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == PlayLink.scheme { model.handle(url) }
        model.openFiles(urls.filter(\.isFileURL))
        WindowPolicy.update()
    }
}

final class MainAppLoginItem: LoginItemService {
    static let shared = MainAppLoginItem()

    var status: LoginItemStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notRegistered: .notRegistered
        default: .notFound
        }
    }

    func register() throws {
        try SMAppService.mainApp.register()
        if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }

    func unregister() throws { try SMAppService.mainApp.unregister() }
}

@MainActor
enum WindowPolicy {
    static func windowOpen(closing: NSWindow? = nil) -> Bool {
        NSApp.windows.contains {
            $0 !== closing && $0.isVisible && !$0.isMiniaturized && $0.styleMask.contains(.titled) && $0.level == .normal
        }
    }

    static func update(closing: NSWindow? = nil) {
        DispatchQueue.main.async {
            let open = windowOpen(closing: closing)
            let menuBarStart = AppDelegate.current?.model.menuBarStart ?? false
            let policy = AppSettings.activationPolicy(menuBarIcon: AppSettings.menuBarIcon(AppDefaults.standard),
                                                      dockSetting: AppSettings.dockIcon(AppDefaults.standard), mainWindowOpen: open,
                                                      menuBarStart: menuBarStart)
            let wanted: NSApplication.ActivationPolicy = policy == .regular ? .regular : .accessory
            if NSApp.activationPolicy() != wanted { NSApp.setActivationPolicy(wanted) }
        }
    }
}

struct MenuBarMenu: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let recent = model.menuBarRecent
        let installed = model.menuBarInstalled
        Group {
            if !recent.isEmpty {
                Section(T("menuBar.recent")) {
                    ForEach(recent) { game in Button(game.name) { model.play(game, withFriends: false) } }
                }
                Divider()
            }
            Menu(T("menuBar.play")) {
                ForEach(installed) { game in Button(game.name) { model.play(game, withFriends: false) } }
            }
            .disabled(installed.isEmpty)
            if model.steamBottle != nil {
                Button(T("menuBar.openSteam")) { model.openSteam() }
            }
            Divider()
            Button(T("menuBar.open")) { model.showMainWindow() }
            Button(T("menuBar.settings")) {
                NSApp.setActivationPolicy(.regular)
                NSApp.activate()
                openSettings()
            }
            .keyboardShortcut(",")
            Divider()
            Button(T("menuBar.quit")) { NSApp.terminate(nil) }.keyboardShortcut("q")
        }
        .onAppear {
            model.openMainWindow = { openWindow(id: "main") }
            model.reloadLibrary()
        }
    }
}

struct MenuBarLabel: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(nsImage: MenuBarIcon.image)
            .onAppear {
                model.openMainWindow = { openWindow(id: "main") }
                DispatchQueue.main.async {
                    if !model.menuBarStart, !NSApp.windows.contains(where: { $0.isVisible && $0.styleMask.contains(.titled) }) { openWindow(id: "main") }
                }
            }
    }
}

enum MenuBarIcon {
    static let image: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let drop = NSRect(x: 3.5, y: 1.5, width: 11, height: 15)
            let w = drop.width, h = drop.height, radius = w / 2
            let top = NSPoint(x: drop.midX, y: drop.maxY)
            let center = NSPoint(x: drop.midX, y: drop.minY + radius)
            let path = NSBezierPath()
            path.move(to: top)
            path.curve(to: NSPoint(x: drop.maxX, y: center.y), controlPoint1: NSPoint(x: drop.midX + w * 0.12, y: drop.maxY - h * 0.22),
                       controlPoint2: NSPoint(x: drop.maxX, y: center.y + h * 0.18))
            path.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 180, clockwise: true)
            path.curve(to: top, controlPoint1: NSPoint(x: drop.minX, y: center.y + h * 0.18),
                       controlPoint2: NSPoint(x: drop.midX - w * 0.12, y: drop.maxY - h * 0.22))
            path.close()
            let play = NSBezierPath()
            play.move(to: NSPoint(x: center.x - 1.8, y: center.y + 3))
            play.line(to: NSPoint(x: center.x + 3, y: center.y))
            play.line(to: NSPoint(x: center.x - 1.8, y: center.y - 3))
            play.close()
            path.append(play.reversed)
            path.windingRule = .evenOdd
            NSColor.black.setFill()
            path.fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = T("ax.menuBar")
        return image
    }()
}
