import Sparkle
import SwiftUI
import TanninKit

extension EnvironmentValues {
    @Entry var updater: SPUUpdater?
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.updater) private var updater
    @AppStorage("showUnsupported", store: AppDefaults.standard) private var showUnsupported = true
    @AppStorage(AppSettings.startSteamKey, store: AppDefaults.standard) private var startSteam = true
    @AppStorage(AppSettings.quitSteamKey, store: AppDefaults.standard) private var quitSteam = false
    @AppStorage(AppSettings.checkUpdatesKey, store: AppDefaults.standard) private var checkUpdates = true
    @AppStorage(AppSettings.updateGameListKey, store: AppDefaults.standard) private var updateGameList = true
    @AppStorage(AppSettings.detailedLogsKey, store: AppDefaults.standard) private var detailedLogs = false
    @AppStorage(IconFrame.key, store: AppDefaults.standard) private var iconFrame = true
    @AppStorage(AppSettings.menuBarIconKey, store: AppDefaults.standard) private var menuBarIcon = false
    @AppStorage(AppSettings.dockIconKey, store: AppDefaults.standard) private var dockIcon = true
    @AppStorage(AppSettings.macAppsShownKey, store: AppDefaults.standard) private var macApps = true
    @AppStorage(AppSettings.installUpdatesKey, store: AppDefaults.standard) private var installUpdates = true
    @State private var showingMacDetails = false
    @State private var startAtLogin = LoginItem.isOn(MainAppLoginItem.shared)

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.settingsTab) {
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
                .onChange(of: iconFrame) { _, _ in
                    IconFrame.apply(paths: model.paths)
                    model.syncMacApps()
                }
                Toggle(T("settings.general.macApps"), isOn: $macApps)
                .onChange(of: macApps) { _, _ in model.syncMacApps() }
                .tourAnchor(.macApps)
                Toggle(isOn: Binding(get: { startAtLogin }, set: { on in
                    try? LoginItem.set(on, defaults: AppDefaults.standard, service: MainAppLoginItem.shared)
                    startAtLogin = LoginItem.isOn(MainAppLoginItem.shared)
                })) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(T("settings.general.startAtLogin"))
                        Text(T("settings.general.startAtLogin.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                .onAppear { startAtLogin = LoginItem.isOn(MainAppLoginItem.shared) }
                Toggle(isOn: $menuBarIcon) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(T("settings.general.menuBar"))
                        Text(T("settings.general.menuBar.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                .tourAnchor(.menuBar)
                Toggle(T("settings.general.dock"), isOn: Binding(get: { AppSettings.showsDockIcon(menuBarIcon: menuBarIcon, dockSetting: dockIcon) },
                                                                 set: { dockIcon = $0 }))
                    .disabled(!menuBarIcon)
                Section {
                    Toggle(isOn: Binding(get: { upscalingOn }, set: { model.setUpscalingDefault($0) })) {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            HStack(spacing: Space.xs) {
                                Text(T("settings.general.metalFX"))
                                MetalFXHelpIcons()
                            }
                            if !T("settings.general.metalFX.hint").isEmpty {
                                Text(T("settings.general.metalFX.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                            }
                        }
                    }
                    .disabled(!model.upscalingSupported)
                    HStack(spacing: Space.m) {
                        Text(upscalingStatus).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: Space.l)
                        if model.measuringMac { ProgressView().controlSize(.small) }
                        if macDetails != nil, !model.measuringMac {
                            Button(T("metalFX.details")) { showingMacDetails = true }
                        }
                        Button(T("settings.general.metalFX.measure")) { model.measureMac() }
                            .disabled(model.measuringMac || !model.upscalingSupported)
                    }
                    .sheet(isPresented: $showingMacDetails) {
                        UpscalingDetailsSheet(title: T("metalFX.details.mac.title"), sections: macDetails.map(UpscalingDetailsSheet.sections) ?? [])
                    }
                }
            }
            .tabItem { Label(T("settings.general"), systemImage: "gearshape") }
            .tag(SettingsTab.general)

            Form {
                Section {
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text(T("settings.engine.choice")).font(TypeStyle.body)
                        if model.appleSiliconMac {
                            ChoiceList(options: model.engineOptions(appleSiliconAvailable: model.appleSiliconEngineAvailable),
                                       selection: model.generalEngineChoice, horizontal: true) { model.generalEngineChoice = $0 }
                        }
                        Text(engineLine).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                LabeledContent(T("settings.engine.installed")) {
                    VStack(alignment: .trailing, spacing: Space.xs) {
                        Text(model.engine?.manifest.displayName ?? "").font(TypeStyle.mono)
                        Text(T("settings.engine.contents")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                HStack(spacing: Space.m) {
                    Button(T("settings.engine.redownload")) { model.setupPage = .checks; model.showSetup = true }
                    Button(T("settings.engine.sources")) {
                        NSWorkspace.shared.open(URL(string: "https://github.com/\(reportRepo)/releases")!)
                    }
                    .buttonStyle(.link)
                }
            }
            .tabItem { Label(T("settings.engine"), systemImage: "cpu") }
            .tag(SettingsTab.engine)

            Form {
                Toggle(T("settings.updates.auto"), isOn: $checkUpdates)
                Toggle(isOn: $installUpdates) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(T("settings.updates.install"))
                        Text(T("settings.updates.install.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                .disabled(!checkUpdates)
                Toggle(T("settings.updates.data"), isOn: $updateGameList)
                    .onChange(of: updateGameList) { _, _ in model.updateGameListIfDue() }
                HStack(spacing: Space.m) {
                    Button(T("settings.updates.check")) { updater?.checkForUpdates() }
                        .disabled(updater?.canCheckForUpdates != true)
                    if let date = UpdateCheck.last() {
                        Text(T("settings.updates.last", date.formatted(date: .abbreviated, time: .shortened)))
                            .font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                if let listDate = AppSettings.defaults.object(forKey: AppSettings.gameListCheckedKey) as? Date {
                    Text(T("settings.updates.list", listDate.formatted(date: .abbreviated, time: .omitted)))
                        .font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
            }
            .tabItem { Label(T("settings.updates"), systemImage: "arrow.triangle.2.circlepath") }
            .tag(SettingsTab.updates)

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
            .tag(SettingsTab.advanced)
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: Size.sheetWidth)
        .fixedSize(horizontal: false, vertical: true)
        .onChange(of: showUnsupported) { _, _ in model.reloadLibrary() }
    }

    private var engineLine: String {
        if !model.appleSiliconMac { return T("settings.engine.intelOnly") }
        let using = T("settings.engine.using", model.engineName(model.generalEngineKind))
        return model.appleSiliconEngineAvailable ? using : using + " " + T("settings.engine.unavailable")
    }

    private var upscalingOn: Bool {
        let _ = model.upscalingRevision
        return MetalFXUpscaling.isOn(defaults: AppDefaults.standard, supported: model.upscalingSupported)
    }

    private var upscalingStatus: String {
        let _ = model.upscalingRevision
        if !model.upscalingSupported { return T("settings.general.metalFX.unsupported") }
        if model.measuringMac { return T("settings.general.metalFX.measuring") }
        guard let result = MetalFXUpscaling.macResult(defaults: AppDefaults.standard) else { return "" }
        return T(result.on ? "settings.general.metalFX.result.on" : "settings.general.metalFX.result.off", String(format: "%.1f", result.milliseconds))
    }

    private var macDetails: MetalFXUpscaling.MacDetails? {
        let _ = model.upscalingRevision
        return MetalFXUpscaling.macDetails(defaults: AppDefaults.standard)
    }
}
