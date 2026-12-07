import SwiftUI
import TanninKit

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("showUnsupported") private var showUnsupported = true
    @AppStorage(AppSettings.startSteamKey) private var startSteam = true
    @AppStorage(AppSettings.quitSteamKey) private var quitSteam = false
    @AppStorage(AppSettings.checkUpdatesKey) private var checkUpdates = true
    @AppStorage(AppSettings.updateGameListKey) private var updateGameList = true
    @AppStorage(AppSettings.detailedLogsKey) private var detailedLogs = false
    @AppStorage(IconFrame.key) private var iconFrame = true

    var body: some View {
        TabView {
            Form {
                Toggle(T("settings.general.showUnsupported"), isOn: $showUnsupported)
                Toggle(T("settings.general.startSteam"), isOn: $startSteam)
                Toggle(T("settings.general.quitSteam"), isOn: $quitSteam)
                Toggle(isOn: $iconFrame) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(T("settings.general.iconFrame"))
                        Text(T("settings.general.iconFrame.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                .onChange(of: iconFrame) { _, _ in IconFrame.apply() }
            }
            .tabItem { Label(T("settings.general"), systemImage: "gearshape") }

            Form {
                LabeledContent(T("settings.engine.installed")) {
                    VStack(alignment: .trailing, spacing: Space.xs) {
                        Text(model.engine?.manifest.displayName ?? "").font(TypeStyle.mono)
                        Text(T("settings.engine.contents")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                Button(T("settings.engine.redownload")) { model.setupPage = .checks; model.showSetup = true }
                Button(T("settings.engine.sources")) {
                    NSWorkspace.shared.open(URL(string: "https://github.com/\(reportRepo)/releases")!)
                }
            }
            .tabItem { Label(T("settings.engine"), systemImage: "cpu") }

            Form {
                Toggle(T("settings.updates.auto"), isOn: $checkUpdates)
                Toggle(T("settings.updates.data"), isOn: $updateGameList)
            }
            .tabItem { Label(T("settings.updates"), systemImage: "arrow.triangle.2.circlepath") }

            Form {
                Toggle(isOn: $detailedLogs) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(T("settings.advanced.debug"))
                        Text(T("settings.advanced.debug.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                Button(T("settings.advanced.logs")) { NSWorkspace.shared.open(model.paths.logs) }
                Button(T("settings.advanced.setup")) { model.setupPage = .welcome; model.showSetup = true }
            }
            .tabItem { Label(T("settings.advanced"), systemImage: "wrench.and.screwdriver") }
        }
        .formStyle(.grouped)
        .frame(width: Size.sheetWidth)
        .onChange(of: showUnsupported) { _, _ in model.reloadLibrary() }
    }
}
