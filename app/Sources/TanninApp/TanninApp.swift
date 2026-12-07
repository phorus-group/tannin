import Sparkle
import SwiftUI
import TanninKit

@main
struct TanninApp: App {
    @State private var model = AppModel()
    private let updater = SPUStandardUpdaterController(startingUpdater: !((Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String) ?? "").isEmpty, updaterDelegate: nil, userDriverDelegate: nil)

    var body: some Scene {
        Window("tannin", id: "main") {
            MainView().environment(model)
        }
        .defaultSize(width: Size.windowDefault.width, height: Size.windowDefault.height)
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            CommandGroup(after: .appInfo) {
                Button(T("menu.checkUpdates")) { updater.checkForUpdates(nil) }
            }
            CommandGroup(replacing: .newItem) {
                Button(T("toolbar.addGame")) { model.addGameOpen = true }.keyboardShortcut("n")
            }
            CommandGroup(after: .sidebar) {
                Button(T("sidebar.games")) { model.page = .games }.keyboardShortcut("1")
                Button(T("sidebar.installed")) { model.page = .installed }.keyboardShortcut("2")
                Button(T("sidebar.steam")) { model.page = .steam }.keyboardShortcut("3")
                Button(T("sidebar.bottles")) { model.page = .bottles }.keyboardShortcut("4")
            }
            CommandMenu(T("menu.game")) {
                Button(T("game.play")) { if let g = currentGame { model.play(g, withFriends: false) } }
                    .keyboardShortcut(.return, modifiers: .command).disabled(currentGame == nil)
                Button(T("game.stop")) { if let g = currentGame { model.stop(g) } }
                    .keyboardShortcut(".", modifiers: .command).disabled(currentGame == nil)
                Button(T("game.menu.log")) { model.openLog(AppModel.steamBottleName) }
                    .keyboardShortcut("l").disabled(currentGame == nil)
                Button(T("game.online.friends")) { model.steamURL("steam://open/friends") }.disabled(currentGame == nil)
            }
            CommandGroup(replacing: .help) {
                Button(T("openAnyway.title")) {
                    NSWorkspace.shared.open(URL(string: "https://github.com/\(reportRepo)#installing")!)
                }
                Button(T("log.report")) { model.reportProblem() }
            }
        }

        Window(T("setup.window.title"), id: "setup") {
            SetupView().environment(model)
                .toolbar {
                    ToolbarItem(placement: .principal) { Text(T("setup.window.title")).font(TypeStyle.headline) }
                }
        }
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Settings {
            SettingsView().environment(model)
        }
    }

    private var currentGame: LibraryGame? {
        if case .game(let appid) = model.page { return model.game(appid) }
        return nil
    }
}
