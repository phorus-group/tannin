import Sparkle
import SwiftUI
import TanninKit

@main
struct TanninApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @AppStorage(AppSettings.menuBarIconKey, store: AppDefaults.standard) private var menuBarIcon = false
    private var model: AppModel { delegate.model }
    static let updaterDelegate = UpdaterDelegate()
    private let updater = SPUStandardUpdaterController(startingUpdater: !((Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String) ?? "").isEmpty, updaterDelegate: TanninApp.updaterDelegate, userDriverDelegate: nil)

    var body: some Scene {
        Window("Tannin", id: "main") {
            MainView().environment(model)
        }
        .defaultSize(width: Size.windowDefault.width, height: Size.windowDefault.height)
        .windowToolbarStyle(.unified(showsTitle: false))
        .handlesExternalEvents(matching: [])
        .commands {
            SidebarCommands()
            CommandGroup(replacing: .appInfo) {
                Button(T("menu.about")) {
                    NSApp.activate()
                    NSApp.orderFrontStandardAboutPanel(options: [.credits: aboutCredits()])
                }
            }
            CommandGroup(after: .appInfo) {
                Button(T("menu.checkUpdates")) { updater.checkForUpdates(nil) }
            }
            CommandGroup(replacing: .newItem) {
                Button(T("toolbar.addGame")) { model.addGameOpen = true }.keyboardShortcut("n")
                Button(T("menu.runProgram")) { model.runWindowsProgram() }.keyboardShortcut("o")
            }
            CommandGroup(after: .sidebar) {
                Button(T("sidebar.games")) { model.page = .games }.keyboardShortcut("1")
                Button(T("sidebar.installed")) { model.page = .installed }.keyboardShortcut("2")
                Button(T("sidebar.steam")) { model.page = .steam }.keyboardShortcut("3")
                Button(T("sidebar.bottles")) { model.page = .bottles }.keyboardShortcut("4")
            }
            CommandMenu(T("menu.game")) {
                Button(T("game.play")) { if let g = currentGame, model.canPlay(g) { model.play(g, withFriends: false) } }
                    .keyboardShortcut(.return, modifiers: .command).disabled(!(currentGame.map(model.canPlay) ?? false))
                Button(T("game.stop")) { if let g = currentGame { model.stop(g) } }
                    .keyboardShortcut(".", modifiers: .command).disabled(currentGame == nil)
                Button(T("game.menu.log")) { if let g = currentGame { model.openGameLog(g.appid, title: g.name) } }
                    .keyboardShortcut("l").disabled(currentGame == nil)
                Button(T("game.online.friends")) { model.steamURL("steam://open/friends") }.disabled(currentGame == nil)
            }
            CommandGroup(replacing: .help) {
                Button(T("menu.tour")) {
                    model.showMainWindow()
                    model.startTour()
                }
                .disabled(model.showSetup)
                Button(T("openAnyway.title")) {
                    NSWorkspace.shared.open(URL(string: "https://github.com/\(reportRepo)#installing")!)
                }
                Button(T("log.report")) { model.reportProblem() }
                Button(T("menu.acknowledgements")) { showAcknowledgements() }
            }
        }

        Window(T("setup.window.title"), id: "setup") {
            SetupView().environment(model)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        .handlesExternalEvents(matching: [])

        Settings {
            SettingsView().environment(model).environment(\.updater, updater.updater)
        }

        MenuBarExtra(isInserted: Binding(get: { AppSettings.showsMenuBarIcon(setting: menuBarIcon, menuBarStart: model.menuBarStart) },
                                         set: { if !$0 { menuBarIcon = false } })) {
            MenuBarMenu().environment(model)
        } label: {
            MenuBarLabel().environment(model)
        }
        .menuBarExtraStyle(.menu)
    }

    private var currentGame: LibraryGame? {
        if case .game(let appid) = model.page { return model.game(appid) }
        return nil
    }
}

func aboutCredits() -> NSAttributedString {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let text = ["about.licence", "about.highball", "about.credits", "about.names"].map { T($0) }.joined(separator: "\n\n")
    return NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
        .foregroundColor: NSColor.secondaryLabelColor,
        .paragraphStyle: paragraph,
    ])
}

func acknowledgementsURL() -> URL? {
    Bundle.main.url(forResource: "tannin-NOTICE", withExtension: "md", subdirectory: "licenses")
}

func showAcknowledgements() {
    guard let url = acknowledgementsURL() else { return }
    NSWorkspace.shared.activateFileViewerSelecting([url])
}

