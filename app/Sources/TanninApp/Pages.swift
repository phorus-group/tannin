import SwiftUI
import TanninKit
import UniformTypeIdentifiers

struct GamePage: View {
    @Environment(AppModel.self) private var model
    let appid: Int
    var fromStore = false

    var body: some View {
        if let game = fromStore ? model.storeGame(appid) : model.game(appid) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    Button {
                        model.page = .games
                        if fromStore { model.addGameOpen = true }
                    } label: { Label(fromStore ? T("game.store.back") : T("game.back"), systemImage: "chevron.left") }
                        .buttonStyle(LinkButtonStyle())
                    HStack(alignment: .top, spacing: Space.xl) {
                        Cover(name: game.name, hue: game.hue, appid: game.appid, art: game.art, width: Size.heroCover.width, height: Size.heroCover.height,
                              dimmed: game.compat == .notSupported)
                        VStack(alignment: .leading, spacing: Space.m) {
                            StatusBadge(compat: game.compat)
                            Text(game.name).font(TypeStyle.largeTitle).foregroundStyle(Palette.textPrimary.color).accessibilityAddTraits(.isHeader)
                            actions(game)
                        }
                    }
                    if model.steamOpenWaitPage == .game(appid) {
                        Banner(.warning, title: T("steam.open.wait"))
                    }
                    if !fromStore, let crashed = model.crashedGame, crashed.appid == appid {
                        Banner(.error, title: crashed.ranFor >= 1 ? T("game.crashed.title", game.name) : T("game.notStarted.title", game.name),
                               message: crashed.ranFor >= 1 ? T("game.crashed.body", AppModel.duration(crashed.ranFor)) : nil) {
                            Button(T("game.crashed.log")) { model.openGameLog(game.appid, title: game.name) }
                                .buttonStyle(SecondaryButtonStyle())
                            if model.canPlay(game) {
                                Button(T("game.crashed.again")) { model.play(game, withFriends: false) }.buttonStyle(SecondaryButtonStyle())
                            }
                        }
                    }
                    if game.compat == .notSupported {
                        notSupported(game)
                    } else {
                        HStack(alignment: .top, spacing: Space.l) {
                            VStack(alignment: .leading, spacing: Space.l) {
                                compatCard(game)
                                if !fromStore { friendsCard(game) }
                                if !fromStore, model.appleSiliconMac { GameEngineCard(game: game) }
                            }
                            details(game).frame(width: Size.sideColumn)
                        }
                    }
                }
                .padding(Space.xl)
            }
            .alert(T("game.engine.setup.title", model.engineName(model.engineKind(for: appid))), isPresented: setupAsk) {
                Button(T("game.engine.setup.confirm")) {
                    model.engineSetupAsk = nil
                    model.setUpSteamBottle(for: model.engineKind(for: appid), then: game)
                }
                Button(T("game.engine.setup.cancel"), role: .cancel) { model.engineSetupAsk = nil }
            } message: {
                Text(T("game.engine.setup.body", game.name))
            }
        } else {
            EmptyState(symbol: "questionmark", title: T("library.title"), message: "") { EmptyView() }
        }
    }

    private var setupAsk: Binding<Bool> {
        Binding(get: { model.engineSetupAsk?.appid == appid }, set: { if !$0 { model.engineSetupAsk = nil } })
    }

    @ViewBuilder private func actions(_ game: LibraryGame) -> some View {
        let running = model.runningGames[game.appid]
        if let running {
            let key = model.friendsGames.contains(game.appid) ? "game.running.friends" : "game.running"
            HStack(spacing: Space.s) {
                Button(T("game.stop")) { model.stop(game) }.buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(".", modifiers: .command)
                Text(T(key, running.formatted(date: .omitted, time: .shortened))).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                moreMenu(game)
            }
            Text(T("game.stop.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
        } else if model.startingGame == game.appid {
            HStack(spacing: Space.s) {
                ProgressView().controlSize(.small)
                VStack(alignment: .leading) {
                    Text(T("game.starting")).font(TypeStyle.headline)
                    Text(T("game.starting.detail")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
            }
        } else if game.compat == .notSupported {
            EmptyView()
        } else if fromStore {
            Button(T("game.menu.store")) { model.openStorePage(game.appid) }.buttonStyle(PrimaryButtonStyle(large: true))
            Text(T("game.store.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
        } else if model.canPlay(game) {
            HStack(spacing: Space.s) {
                Button(T("game.play")) { model.play(game, withFriends: false) }
                    .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
                    .tourAnchor(.play)
                moreMenu(game)
            }
        } else if let installed = game.installed {
            VStack(alignment: .leading, spacing: Space.m) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    if let fraction = installed.downloadFraction {
                        ProgressBar(value: fraction)
                        Text(T("game.installing", AppModel.bytes(installed.bytesDownloaded), AppModel.bytes(installed.bytesToDownload)))
                            .font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    } else {
                        ProgressView().progressViewStyle(.linear)
                    }
                }
                .frame(width: Size.inlineProgress)
                Button(T("game.installing.show")) { model.steamURL("steam://open/downloads") }.buttonStyle(SecondaryButtonStyle())
            }
        } else {
            HStack(spacing: Space.s) {
                Button(game.compat == .fails ? T("game.fails.install") : T("game.install")) { model.steamURL("steam://install/\(game.appid)") }
                    .buttonStyle(game.compat == .fails ? AnyButtonStyle(SecondaryButtonStyle(large: true)) : AnyButtonStyle(PrimaryButtonStyle(large: true)))
                moreMenu(game)
            }
            Text(T("game.install.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func moreMenu(_ game: LibraryGame) -> some View {
        Menu(T("game.more")) {
            if let folder = game.installed?.installFolder {
                Button(T("game.menu.files")) { NSWorkspace.shared.activateFileViewerSelecting([folder]) }
            }
            Button(T("game.menu.log")) { model.openGameLog(game.appid, title: game.name) }
            Button(T("game.menu.bottle")) { model.page = .bottle(model.gameBottle(game.appid)?.name ?? AppModel.steamBottleName) }
            Button(T("game.menu.store")) { model.openStorePage(game.appid) }
            Button(T("game.menu.report")) { model.reportProblem() }
            if game.installed != nil { Button(T("game.menu.uninstall")) { model.steamURL("steam://uninstall/\(game.appid)") } }
        }
        .fixedSize()
    }

    private func compatCard(_ game: LibraryGame) -> some View {
        Card {
            SectionTitle(text: T("game.compat.title"))
            switch game.compat {
            case .works, .issues, .fails:
                let key = game.compat == .works ? "game.compat.works" : game.compat == .issues ? "game.compat.issues" : "game.compat.fails"
                if !T(key).isEmpty { Text(T(key)).font(TypeStyle.body) }
                if game.compat == .issues {
                    ForEach(Array((model.entry(game.appid)?.knownIssues ?? []).enumerated()), id: \.offset) { _, issue in
                        Label(issue.shown, systemImage: "exclamationmark.triangle")
                            .font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityElement(children: .ignore)
                            .helpTip(T("game.compat.issue.help"), label: T("ax.issue", issue.shown))
                    }
                }
            case .untested, .notSupported:
                if !T("game.compat.untested").isEmpty {
                    Text(T("game.compat.untested")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                }
            }
            if let line = AppModel.lastTestLine(model.entry(game.appid)) {
                Text(line).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            }
            Button(T("game.compat.report")) { model.reportResult(game) }.buttonStyle(SecondaryButtonStyle())
            Divider().overlay(Palette.separator.color)
            SectionTitle(text: T("game.anticheat.title"))
            Text(antiCheatLine(game)).font(TypeStyle.body)
        }
    }

    private func antiCheatLine(_ game: LibraryGame) -> String {
        guard let name = game.antiCheat else { return T("game.anticheat.none") }
        return game.kernelAntiCheat ? T("game.anticheat.kernel", name) : T("game.anticheat.user", name)
    }

    @ViewBuilder private func friendsCard(_ game: LibraryGame) -> some View {
        Card {
            SectionTitle(text: T("game.online.title"))
            if model.runningGames[game.appid] != nil {
                if model.friendsGames.contains(game.appid) {
                    Text(T("game.online.running")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                    Button(T("game.online.friends")) { model.steamURL("steam://open/friends") }.buttonStyle(SecondaryButtonStyle())
                    Text(T("game.online.stuck")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(T("game.online.solo")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                }
            } else {
                HStack(spacing: Space.s) {
                    if game.installed?.isFullyInstalled == true, model.startingGame != game.appid {
                        Button(T("game.online.play")) { model.play(game, withFriends: true) }.buttonStyle(SecondaryButtonStyle())
                            .tourAnchor(.play)
                    }
                    Button(T("game.online.friends")) { model.steamURL("steam://open/friends") }.buttonStyle(SecondaryButtonStyle())
                    Button(T("game.online.guide")) { model.friendsSheetOpen = true }.buttonStyle(LinkButtonStyle())
                }
            }
        }
    }

    private func details(_ game: LibraryGame) -> some View {
        Card {
            SectionTitle(text: T("game.details.title"))
            InfoRow(label: T("game.details.store"), value: "Steam")
            if !fromStore {
                if let installed = game.installed, installed.sizeOnDisk > 0 {
                    InfoRow(label: T("game.details.size"), value: AppModel.bytes(installed.sizeOnDisk))
                }
                InfoRow(label: T("game.details.bottle"), value: model.gameBottle(game.appid)?.name ?? AppModel.steamBottleName)
                if let renderer = game.renderer {
                    InfoRow(label: T("game.details.graphics"), value: Renderer(rawValue: renderer).map(Renderer.displayName) ?? renderer)
                }
                InfoRow(label: T("game.details.engine"), value: model.engineName(model.engineKind(for: game.appid)))
                if model.showsVulkanChoice(game.appid), let driver = model.vulkanDriver(for: game.appid) {
                    InfoRow(label: T("game.details.vulkan"), value: driver.displayName)
                }
                if game.installed != nil, model.upscalingApplies(game.appid) {
                    Divider().overlay(Palette.separator.color)
                    UpscalingSwitch(game: game)
                }
                if model.menuBarInstalled.contains(game) {
                    Divider().overlay(Palette.separator.color)
                    MacAppSwitch(label: T("game.macApp"), libraryID: PlayLink.Target.steam(appid: game.appid).libraryID)
                }
            }
        }
    }

    private func notSupported(_ game: LibraryGame) -> some View {
        Card {
            SectionTitle(text: T("game.notSupported.title"))
            Text(T("game.notSupported.body", game.name, game.antiCheat ?? "")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
            Divider().overlay(Palette.separator.color)
            SectionTitle(text: T("game.notSupported.other"))
            Text(T("game.notSupported.none")).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color)
            Button(T("game.compat.report")) { model.reportResult(game) }.buttonStyle(SecondaryButtonStyle())
        }
    }
}

struct MacAppSwitch: View {
    @Environment(AppModel.self) private var model
    @AppStorage(AppSettings.macAppsShownKey, store: AppDefaults.standard) private var macApps = true
    let label: String
    let libraryID: String

    var body: some View {
        let _ = (macApps, model.macAppsRevision)
        HStack {
            Text(label).font(TypeStyle.body)
            Spacer(minLength: Space.l)
            Toggle(label, isOn: Binding(get: { model.macAppShown(libraryID) }, set: { model.setMacApp(libraryID, shown: $0) }))
                .toggleStyle(.switch).labelsHidden()
        }
    }
}

struct UpscalingSwitch: View {
    @Environment(AppModel.self) private var model
    @State private var confirming = false
    @State private var showingDetails = false
    @State private var showingProgress = false
    let game: LibraryGame

    var body: some View {
        let _ = model.upscalingRevision
        let id = PlayLink.Target.steam(appid: game.appid).libraryID
        let calibrating = MetalFXUpscaling.isCalibrating(id, defaults: AppDefaults.standard)
        let measured = MetalFXUpscaling.gameMeasurement(id, defaults: AppDefaults.standard)
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.s) {
                Text(T("game.metalFX")).font(TypeStyle.body).lineLimit(1).fixedSize()
                MetalFXHelpIcons()
                Spacer(minLength: Space.l)
                Toggle(T("game.metalFX"), isOn: Binding(get: { model.upscalingOn(game.appid) }, set: { model.setUpscaling(game.appid, on: $0) }))
                    .toggleStyle(.switch).labelsHidden()
            }
            if let note = note(measured, calibrating: calibrating) {
                HStack(spacing: Space.xs) {
                    Text(note).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
                    if calibrating {
                        InfoTip(text: T("game.metalFX.calibrating.info"))
                    } else if case .upscaled = measured {
                        InfoTip(text: T("game.metalFX.result.info"))
                    }
                }
            }
            if calibrating {
                CalibrationStatusView(appid: game.appid, compact: true)
            }
            HStack(spacing: Space.m) {
                if calibrating {
                    Button(T("game.metalFX.progress")) { showingProgress = true }.buttonStyle(LinkButtonStyle())
                    Button(T("game.metalFX.calibrate.stop")) { model.stopCalibratingUpscaling(game.appid) }.buttonStyle(LinkButtonStyle())
                } else {
                    Button(T("game.metalFX.calibrate")) { confirming = true }
                        .buttonStyle(LinkButtonStyle())
                        .disabled(game.installed?.isFullyInstalled != true || model.runningGames[game.appid] != nil)
                }
                if measured != nil {
                    Button(T("metalFX.details")) { showingDetails = true }.buttonStyle(LinkButtonStyle())
                }
            }
        }
        .onAppear { model.collectUpscaling(game.appid, removeStatus: model.runningGames[game.appid] == nil) }
        .sheet(isPresented: $showingDetails) {
            UpscalingDetailsSheet(title: T("metalFX.details.game.title", game.name),
                                  sections: MetalFXUpscaling.gameDetails(id, defaults: AppDefaults.standard).map(UpscalingDetailsSheet.sections) ?? [])
        }
        .sheet(isPresented: $showingProgress) { CalibrationProgressSheet(game: game) }
        .alert(T("game.metalFX.calibrate.title", game.name), isPresented: $confirming) {
            Button(T("game.metalFX.calibrate.confirm")) { model.calibrateUpscaling(game) }
            Button(T("game.metalFX.calibrate.cancel"), role: .cancel) {}
        } message: {
            Text(T("game.metalFX.calibrate.body"))
        }
    }

    private func note(_ measured: MetalFXUpscaling.GameMeasurement?, calibrating: Bool) -> String? {
        if calibrating { return T("game.metalFX.calibrating") }
        switch measured {
        case .upscaled:
            guard let result = MetalFXUpscaling.gameResult(PlayLink.Target.steam(appid: game.appid).libraryID, defaults: AppDefaults.standard) else { return nil }
            let key = result.turnedOn.map { $0 ? "game.metalFX.result.on" : "game.metalFX.result.off" } ?? "game.metalFX.result"
            return T(key, String(format: "%.0f", result.with), String(format: "%.0f", result.without))
        case .fullResolution:
            return T("game.metalFX.full")
        case nil:
            return model.upscalingOn(game.appid) && !T("game.metalFX.lower").isEmpty ? T("game.metalFX.lower") : nil
        }
    }
}

struct CalibrationStatusView: View {
    @Environment(AppModel.self) private var model
    let appid: Int
    var compact = false
    var requested = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let _ = model.upscalingRevision
            let live = model.runningGames[appid] == nil ? nil
                : model.gameBottle(appid).flatMap { MetalFXUpscaling.status(appid: appid, bottle: $0.url, now: context.date) }
            let stopped = live.map { $0.phase == .stopped }
                ?? MetalFXUpscaling.calibrationStopped(PlayLink.Target.steam(appid: appid).libraryID, defaults: AppDefaults.standard)
            let all = Self.lines(status: live, running: model.runningGames[appid] != nil, since: model.runningGames[appid], now: context.date,
                                 measured: model.gameMeasured(appid), stopped: stopped, requested: requested)
            VStack(alignment: .leading, spacing: Space.xs) {
                if let live, !stopped {
                    ProgressView(value: CalibrationReport.make(status: live, samples: []).progress).progressViewStyle(.linear)
                        .tint(Palette.accentFill.color)
                }
                ForEach(Array(all.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                        Text(line.text).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                            .fixedSize(horizontal: false, vertical: true)
                        if let info = line.info, !compact { InfoTip(text: info) }
                    }
                }
            }
        }
    }

    static let firstFramesLimit: TimeInterval = 15

    static func lines(status: MetalFXUpscaling.CalibrationStatus?, running: Bool, since: Date?, now: Date, measured: Bool?,
                      stopped: Bool, requested: Bool = false) -> [(text: String, info: String?)] {
        if stopped {
            let line = (text: T("game.metalFX.status.stopped", status?.failed.limit ?? 6), info: String?.none)
            return running ? [line] : [line, (T("game.metalFX.progress.notRunning"), nil)]
        }
        guard running else { return [(T("game.metalFX.progress.notRunning"), nil)] }
        let elapsed = max(now.timeIntervalSince(since ?? now), 0)
        guard let status else {
            if measured == false || elapsed > firstFramesLimit { return [(T("game.metalFX.status.notMeasured"), nil)] }
            return [(T("game.metalFX.status.waiting"), nil)]
        }
        let seconds = Int(elapsed)
        var lines: [(text: String, info: String?)] = [(T("game.metalFX.status.elapsed", String(format: "%d:%02d", seconds / 60, seconds % 60)), nil)]
        if status.paused { lines.append((T("game.metalFX.status.paused"), T("game.metalFX.status.paused.info"))) }
        let fps = String(format: "%.0f", status.fps ?? 0)
        let measurement = status.measurements.count + 1
        switch status.phase {
        case .start: lines.append((T("game.metalFX.line.start", status.wait.value, status.wait.limit, fps), nil))
        case .steady: lines.append((T("game.metalFX.line.steady", measurement, status.steady.value, status.steady.limit, fps), nil))
        case .measure: lines.append((T("game.metalFX.line.measure", measurement, status.window.value, fps), nil))
        case .done: lines.append((T("game.metalFX.line.done"), nil))
        case .stopped: break
        }
        if requested, status.canMeasureNow { lines.append((T("game.metalFX.progress.requested"), nil)) }
        return lines
    }
}

struct AnyButtonStyle: ButtonStyle {
    private let make: (Configuration) -> AnyView
    init<S: ButtonStyle>(_ style: S) { make = { AnyView(style.makeBody(configuration: $0)) } }
    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}

struct SteamPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                HStack(spacing: Space.m) {
                    Image(systemName: "gamecontroller.fill").font(.system(size: Size.iconMedium)).foregroundStyle(Palette.accent.color)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: Space.xs) {
                        PageTitle(text: T("steam.title"))
                        Text(status).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                    Spacer()
                    if model.steamBottle == nil {
                        Button(T("steam.install")) { model.setupPage = .steamOffer; model.showSetup = true }.buttonStyle(PrimaryButtonStyle())
                    } else if !model.steamRepairing {
                        if model.steamRunning && !model.steamBroken { Button(T("steam.quit")) { model.quitSteam() }.buttonStyle(SecondaryButtonStyle()) }
                        Button(T("steam.open")) { model.openSteam() }.buttonStyle(PrimaryButtonStyle())
                    }
                }
                .tourAnchor(.steam)
                if model.steamOpenWaitPage == .steam {
                    Banner(.warning, title: T("steam.open.wait"))
                }
                Card {
                    ForEach(model.steamEngineKinds, id: \.self) { SteamEngineRow(kind: $0) }
                }
                if model.steamBottle == nil {
                    if !T("steam.missing.body").isEmpty { Text(T("steam.missing.body")).font(TypeStyle.body) }
                } else {
                    if model.steamBroken && !model.steamRepairing {
                        Banner(.error, title: T("steam.broken.title"), message: T("steam.broken.body").isEmpty ? nil : T("steam.broken.body")) {
                            Button(T("steam.repair")) { model.repairSteam() }.buttonStyle(SecondaryButtonStyle())
                        }
                    }
                    if model.steamRepairing {
                        Card {
                            SectionTitle(text: T("steam.repairing"))
                            SteamSteps()
                        }
                    }
                    if model.macSteamOpen {
                        Banner(.warning, title: T("macSteam.warning")) {
                            Button(T("macSteam.quit")) { model.quitMacSteam() }.buttonStyle(SecondaryButtonStyle())
                        }
                    }
                    Card {
                        if let version = (model.runningSteam.flatMap { SteamLibrary.steamRoot(of: $0) } ?? model.steamRoot).flatMap(SteamLibrary.clientVersion) {
                            InfoRow(label: T("steam.info.version"), value: version, mono: true)
                        }
                        InfoRow(label: T("steam.info.bottle"), value: model.runningSteam?.name ?? AppModel.steamBottleName)
                        InfoRow(label: T("steam.info.games"), value: "\(model.games.filter { $0.installed?.isFullyInstalled == true }.count)")
                        Divider().overlay(Palette.separator.color)
                        MacAppSwitch(label: T("steam.macApp"), libraryID: PlayLink.Target.launcher(id: "steam").libraryID)
                    }
                    Card {
                        HStack(spacing: Space.l) {
                            VStack(alignment: .leading, spacing: Space.xs) {
                                SectionTitle(text: T("steam.repair"))
                                Text(T("steam.repair.hint")).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color)
                            }
                            Spacer(minLength: 0)
                            Button(T("steam.repair")) { model.repairSteam() }.buttonStyle(SecondaryButtonStyle()).disabled(model.steamRepairing)
                        }
                    }
                }
            }
            .padding(Space.xl)
        }
    }

    private var status: String {
        model.steamRunning ? T("steam.status.running") : model.steamBottle == nil ? T("steam.status.missing") : T("steam.status.off")
    }
}

struct SteamEngineRow: View {
    @Environment(AppModel.self) private var model
    let kind: EngineKind

    var body: some View {
        let state = T("steam.engine.\(model.steamInstall(for: kind).rawValue)")
        HStack(spacing: Space.s) {
            InfoRow(label: model.engineName(kind), value: state)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(T("ax.steamEngine", model.engineName(kind), state))
            InfoTip(text: T(kind == .appleSilicon ? "engine.info.appleSilicon" : "engine.info.intel"))
        }
    }
}

struct BottlesPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                VStack(alignment: .leading, spacing: Space.l) {
                    HStack {
                        PageTitle(text: T("bottles.title"))
                        Spacer()
                        Button { model.newBottleOpen = true } label: { Label(T("bottles.new"), systemImage: "plus") }.buttonStyle(SecondaryButtonStyle())
                    }
                    Text(T("bottles.intro")).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color)
                }
                .tourAnchor(.bottles)
                if model.bottles.isEmpty {
                    EmptyState(symbol: "shippingbox", title: T("bottles.empty.title"), message: T("bottles.empty.body")) { EmptyView() }
                } else {
                    Card {
                        ForEach(model.bottles, id: \.name) { bottle in
                            Button { model.page = .bottle(bottle.name) } label: {
                                HStack(spacing: Space.m) {
                                    Image(systemName: "shippingbox.fill").font(TypeStyle.rowSymbol).foregroundStyle(Palette.accent.color)
                                    VStack(alignment: .leading, spacing: Space.xs) {
                                        Text(bottle.name).font(TypeStyle.headline)
                                        Text(bottle.settings.pins.count == 1 ? T("bottles.row.one", model.size(of: bottle)) : T("bottles.row", bottle.settings.pins.count, model.size(of: bottle)))
                                            .font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(Palette.textSecondary.color)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if bottle.name != model.bottles.last?.name { Divider().overlay(Palette.separator.color) }
                        }
                    }
                }
            }
            .padding(Space.xl)
        }
    }
}

struct BottlePage: View {
    @Environment(AppModel.self) private var model
    let name: String
    @State private var choosing = false

    var body: some View {
        if let bottle = model.bottles.first(where: { $0.name == name }) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    Button { model.page = .bottles } label: { Label(T("bottles.title"), systemImage: "chevron.left") }.buttonStyle(LinkButtonStyle())
                    HStack {
                        Text(bottle.name).font(TypeStyle.largeTitle).foregroundStyle(Palette.textPrimary.color).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button(T("bottle.finder")) { NSWorkspace.shared.activateFileViewerSelecting([bottle.url]) }.buttonStyle(SecondaryButtonStyle())
                        Button(T("bottle.run")) { choosing = true }.buttonStyle(PrimaryButtonStyle())
                    }
                    Card {
                        SectionTitle(text: T("bottle.programs"))
                        ForEach(bottle.settings.pins, id: \.id) { pin in Text(pin.name).font(TypeStyle.body) }
                    }
                    Card {
                        SectionTitle(text: T("bottle.settings"))
                        InfoRow(label: T("bottle.windows"), value: windowsName(bottle.settings.windowsVersion))
                        InfoRow(label: T("bottle.graphics"), value: AppModel.graphicsLine(bottle.settings))
                        HStack(alignment: .top) {
                            Text(T("bottle.retina")).font(TypeStyle.body)
                            Spacer(minLength: Space.l)
                            Toggle(T("bottle.retina"), isOn: Binding(get: {
                                bottle.settings.autoScale || bottle.settings.retinaAt100 || bottle.settings.dpiScale > 96
                            }, set: { on in
                                var b = bottle
                                b.settings.autoScale = on
                                b.settings.retinaAt100 = false
                                if !on { b.settings.dpiScale = 96 }
                                model.saveSettings(of: b)
                            }))
                            .toggleStyle(.switch).labelsHidden()
                        }
                        Divider().overlay(Palette.separator.color)
                        InfoRow(label: T("bottle.engine"), value: model.engine(for: bottle)?.manifest.displayName ?? bottle.settings.engineID, mono: true)
                        InfoRow(label: T("bottle.size"), value: model.size(of: bottle))
                        InfoRow(label: T("bottle.location"), value: (bottle.url.path as NSString).abbreviatingWithTildeInPath, mono: true)
                    }
                    HStack {
                        Spacer()
                        Button(T("bottle.delete")) { model.bottleToDelete = bottle }.buttonStyle(SecondaryButtonStyle(destructive: true))
                    }
                }
                .padding(Space.xl)
            }
            .fileImporter(isPresented: $choosing, allowedContentTypes: Self.programTypes) { result in
                if case .success(let url) = result { model.run(url, in: bottle) }
            }
        }
    }

    static var programTypes: [UTType] {
        ["exe", "msi", "bat"].compactMap { UTType(filenameExtension: $0) }
    }
}

func windowsName(_ version: WindowsVersion) -> String {
    switch version {
    case .win7: "Windows 7"
    case .win8: "Windows 8"
    case .win81: "Windows 8.1"
    case .win10: "Windows 10"
    case .win11: "Windows 11"
    }
}

struct GameEngineCard: View {
    @Environment(AppModel.self) private var model
    let game: LibraryGame

    var body: some View {
        let _ = model.engineChoiceRevision
        Card {
            SectionTitle(text: T("game.engine.title"))
            HStack(spacing: Space.xs) {
                Text(T("game.engine")).font(TypeStyle.body)
                InfoTip(text: T("game.engine.info"))
            }
            ChoiceList(options: model.engineOptions(for: game.appid), selection: model.engineChoice(for: game.appid)) { model.setEngineChoice($0, for: game.appid) }
                .disabled(model.runningGames[game.appid] != nil)
            if let kind = model.engineBottleSetup {
                HStack(spacing: Space.s) {
                    ProgressView().controlSize(.small)
                    Text(T("game.engine.setup.running", model.engineName(kind))).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
            }
            if model.engineBottleReady == game.appid {
                Text(T("game.engine.signIn")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if model.showsVulkanChoice(game.appid) {
                Divider().overlay(Palette.separator.color)
                HStack(spacing: Space.xs) {
                    Text(T("game.vulkan")).font(TypeStyle.body)
                    InfoTip(text: T("vulkan.info"))
                }
                ChoiceList(options: vulkanOptions, selection: model.vulkanChoice(for: game.appid)) { model.setVulkanChoice($0, for: game.appid) }
                    .disabled(model.runningGames[game.appid] != nil)
            }
        }
    }

    private var vulkanOptions: [ChoiceOption<VulkanDriver?>] {
        [ChoiceOption(value: nil, label: T("game.vulkan.automatic"), info: T("vulkan.info.automatic")),
         ChoiceOption(value: .kosmicKrisp, label: VulkanDriver.kosmicKrisp.displayName, info: T("vulkan.info.kosmicKrisp"),
                      warning: T("vulkan.warning.kosmicKrisp")),
         ChoiceOption(value: .moltenVK, label: VulkanDriver.moltenVK.displayName, info: T("vulkan.info.moltenVK"))]
    }
}
