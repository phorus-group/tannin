import AppKit
import SwiftUI
import TanninKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    lazy var model = AppModel()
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
        WindowPolicy.update()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        AppSettings.quitsWithLastWindow(menuBarIcon: AppSettings.menuBarIcon(.standard))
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

@MainActor
enum WindowPolicy {
    static func update(closing: NSWindow? = nil) {
        DispatchQueue.main.async {
            let open = NSApp.windows.contains {
                $0 !== closing && $0.isVisible && !$0.isMiniaturized && $0.styleMask.contains(.titled) && $0.level == .normal
            }
            let policy = AppSettings.activationPolicy(menuBarIcon: AppSettings.menuBarIcon(.standard),
                                                      dockSetting: AppSettings.dockIcon(.standard), mainWindowOpen: open)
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
                    if !NSApp.windows.contains(where: { $0.isVisible && $0.styleMask.contains(.titled) }) { openWindow(id: "main") }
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
