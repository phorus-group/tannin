import SwiftUI
import TanninKit

struct MainView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            Sidebar().navigationSplitViewColumnWidth(Size.sidebarWidth)
        } detail: {
            VStack(spacing: 0) {
                page.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .background(Palette.surface.color)
            .toolbar {
                if #available(macOS 26.0, *) {
                    ToolbarSpacer(.flexible)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { model.addGameOpen = true } label: { Label(T("toolbar.addGame"), systemImage: "plus").labelStyle(.titleAndIcon).fixedSize() }
                        .keyboardShortcut("n")
                        .tourAnchor(.addGame)
                }
            }
            .searchable(text: $model.search, placement: .toolbar, prompt: T("toolbar.search"))
            .onChange(of: model.search) { _, value in
                if !value.isEmpty, model.page != .games && model.page != .installed { model.page = .games }
            }
        }
        .tint(Palette.accent.color)
        .frame(minWidth: Size.windowMin.width, minHeight: Size.windowMin.height)
        .sheet(isPresented: $model.addGameOpen, onDismiss: { model.addGameTab = 0 }) { AddGameSheet() }
        .sheet(isPresented: $model.newBottleOpen) { NewBottleSheet() }
        .sheet(isPresented: $model.friendsSheetOpen) { FriendsSheet() }
        .sheet(isPresented: Binding(get: { model.programChoice != nil }, set: { if !$0 { model.programChoice = nil } })) { ProgramChoiceSheet() }
        .sheet(isPresented: Binding(get: { model.logSubject != nil }, set: { if !$0 { model.logSubject = nil } })) { LogSheet() }
        .alert(model.bottleToDelete.map { T("bottle.delete.title", $0.name) } ?? "",
               isPresented: Binding(get: { model.bottleToDelete != nil }, set: { if !$0 { model.bottleToDelete = nil } })) {
            Button(T("bottle.delete.confirm"), role: .destructive) {
                if let b = model.bottleToDelete { model.deleteBottle(b) }
            }
            Button(T("bottle.delete.cancel"), role: .cancel) {}
        } message: {
            Text(model.bottleToDelete == nil ? "" : T("bottle.delete.body"))
        }
        .alert(model.alert?.title ?? "", isPresented: Binding(get: { model.alert != nil }, set: { if !$0 { model.alert = nil } })) {
            Button(T("alert.ok")) { model.alert = nil }
        } message: {
            Text(model.alert?.message ?? "")
        }
        .onAppear {
            model.openMainWindow = { openWindow(id: "main") }
            TourController.shared.openSettings = { openSettings() }
            if model.showSetup { openWindow(id: "setup") }
            startTourIfDue()
        }
        .onChange(of: model.showSetup) { _, show in if show { openWindow(id: "setup") } else { startTourIfDue() } }
        .onChange(of: model.tour) { _, _ in TourController.shared.follow(model) }
    }

    private func startTourIfDue() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            guard model.tour == nil,
                  GuidedTour.startsAutomatically(shown: AppDefaults.standard.bool(forKey: GuidedTour.shownKey), setupOpen: model.showSetup)
            else { return }
            model.startTour()
        }
    }

    @ViewBuilder private var page: some View {
        switch model.page {
        case .games: LibraryPage(installedOnly: false)
        case .installed: LibraryPage(installedOnly: true)
        case .game(let appid): GamePage(appid: appid)
        case .storeGame(let appid): GamePage(appid: appid, fromStore: true)
        case .steam: SteamPage()
        case .bottles: BottlesPage()
        case .bottle(let name): BottlePage(name: name)
        case .program(let id): ProgramPage(id: id)
        }
    }
}

struct Sidebar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        List(selection: Binding(get: { sidebarSelection }, set: { if let p = $0 { model.page = p } })) {
            Section(T("sidebar.section.library")) {
                Label(T("sidebar.games"), systemImage: "square.grid.2x2").tag(Page.games)
                Label(T("sidebar.installed"), systemImage: "arrow.down.circle").tag(Page.installed)
            }
            Section(T("sidebar.section.stores")) {
                Label {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(T("sidebar.steam"))
                        HStack(spacing: Space.xs) {
                            Circle().fill(model.steamRunning ? Palette.statusWorks.color : Palette.statusUntested.color)
                                .frame(width: Size.statusDot, height: Size.statusDot)
                            Text(steamLine).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
                        }
                    }
                } icon: { Image(systemName: "gamecontroller") }
                .tag(Page.steam)
                .accessibilityLabel(T("ax.steamRow", steamLine))
            }
            Section(T("sidebar.section.manage")) {
                Label(T("sidebar.bottles"), systemImage: "shippingbox").tag(Page.bottles)
            }
        }
        .listStyle(.sidebar)
    }

    private var sidebarSelection: Page? {
        switch model.page {
        case .game, .storeGame, .program: .games
        case .bottle: .bottles
        default: model.page
        }
    }

    private var steamLine: String {
        model.steamBottle == nil ? T("sidebar.steam.missing") : model.steamRunning ? T("sidebar.steam.running") : T("sidebar.steam.off")
    }
}

struct PageTitle: View {
    let text: String
    var detail: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(text).font(TypeStyle.title).foregroundStyle(Palette.textPrimary.color).accessibilityAddTraits(.isHeader)
            if let detail { Text(detail).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color) }
        }
    }
}

struct LibraryPage: View {
    @Environment(AppModel.self) private var model
    let installedOnly: Bool

    var body: some View {
        let games = model.listedGames.filter { !installedOnly || $0.installed != nil }
        let programs = model.listedPrograms
        let count = games.count + programs.count
        Group {
            if model.steamBottle == nil && model.games.isEmpty && model.programs.isEmpty {
                VStack(spacing: 0) {
                    EngineUpdateBanner().padding(Space.xl)
                    EmptyState(symbol: "square.grid.2x2", title: T("library.empty.title"), message: T("library.empty.body")) {
                        Button(T("library.empty.addProgram")) { model.addGameOpen = true }.buttonStyle(SecondaryButtonStyle())
                        Button(T("library.empty.installSteam")) { model.setupPage = .steamOffer; model.showSetup = true }.buttonStyle(PrimaryButtonStyle())
                    }
                    .tourAnchor(.library)
                }
            } else if !model.libraryLoaded {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.l) {
                        HStack(spacing: Space.s) {
                            PageTitle(text: installedOnly ? T("library.installed.title") : T("library.title"))
                            ProgressView().controlSize(.small)
                            Text(T("library.loading")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                        }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: Size.coverWidth, maximum: Size.coverWidth), spacing: Space.l, alignment: .top)],
                                  alignment: .leading, spacing: Space.xl) {
                            ForEach(0..<8, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: Radius.m).fill(Palette.separator.color)
                                    .frame(width: Size.coverWidth, height: Size.coverHeight)
                            }
                        }
                        .accessibilityHidden(true)
                    }
                    .padding(Space.xl)
                }
            } else if !model.search.isEmpty && count == 0 {
                EmptyState(symbol: "magnifyingglass", title: T("library.search.none", model.search), message: T("library.search.hint")) {
                    Button(T("library.search.add")) { model.addGameOpen = true }.buttonStyle(SecondaryButtonStyle())
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.l) {
                        EngineUpdateBanner()
                        if model.steamBottle != nil && model.games.isEmpty {
                            Banner(.error, title: T("library.error.title"), message: T("library.error.body")) {
                                Button(T("library.error.openSteam")) { model.openSteam() }.buttonStyle(SecondaryButtonStyle())
                            }
                        }
                        PageTitle(text: installedOnly ? T("library.installed.title") : T("library.title"), detail: count == 1 ? T("library.count.one") : T("library.count", count))
                        let hidden = model.games.filter { $0.compat == .notSupported }.count
                        if !model.showUnsupported && hidden > 0 {
                            Text(hidden == 1 ? T("library.unsupportedHidden.one") : T("library.unsupportedHidden", hidden)).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                        }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: Size.coverWidth, maximum: Size.coverWidth), spacing: Space.l, alignment: .top)],
                                  alignment: .leading, spacing: Space.xl) {
                            ForEach(games) { game in
                                CoverTile(game: game).background { if game.id == games.first?.id { TourAnchor(stop: .library) } }
                            }
                            ForEach(programs) { program in ProgramTile(program: program) }
                        }
                    }
                    .padding(Space.xl)
                }
            }
        }
        .onAppear { if model.libraryLoaded { model.reloadLibrary() } }
    }
}

struct CoverTile: View {
    @Environment(AppModel.self) private var model
    let game: LibraryGame

    var body: some View {
        Button { model.page = .game(game.appid) } label: {
            VStack(alignment: .leading, spacing: Space.xs) {
                Cover(name: game.name, hue: game.hue, appid: game.appid, art: game.art, dimmed: game.compat == .notSupported)
                Text(game.name).font(TypeStyle.headline).foregroundStyle(Palette.textPrimary.color).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                StatusBadge(compat: game.compat, opensOnClick: false)
                Text(installLine).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
            }
            .frame(width: Size.coverWidth, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(T("ax.cover", game.name, game.compat.label, installLine))
    }

    private var installLine: String {
        if model.runningGames[game.appid] != nil { return T("cover.running") }
        guard let installed = game.installed else { return T("cover.notInstalled") }
        return installed.isFullyInstalled ? T("cover.installed") : T("cover.installing", Int((installed.downloadFraction ?? 0) * 100))
    }
}

struct EngineUpdateBanner: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if !model.unmovedBottles.isEmpty {
            VStack(spacing: Space.s) {
                ForEach(model.unmovedBottles.keys.sorted(), id: \.self) { name in
                    Banner(.warning, title: T("update.bottle.notMoved.title", name), message: T("update.bottle.notMoved.body", model.unmovedBottles[name] ?? "")) {}
                }
            }
        }
        switch model.engineUpdate {
        case .available:
            Banner(.info, title: T("update.engine.banner")) {
                Button(T("update.engine.install")) { model.installEngineUpdate() }.buttonStyle(SecondaryButtonStyle())
            }
        case .installing(let fraction):
            Banner(.info, title: T("update.engine.installing")) {
                ProgressBar(value: fraction).frame(width: Size.inlineProgress)
            }
        case .blocked(let file):
            Banner(.warning, title: T("setup.engine.blocked.title"), message: T("setup.engine.blocked.body", file)) {
                Button(T("setup.engine.blocked.button")) {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension")!)
                }
                .buttonStyle(SecondaryButtonStyle())
                Button(T("setup.engine.blocked.retry")) { model.checkEngineUpdateAgain() }.buttonStyle(SecondaryButtonStyle())
            }
        case nil:
            EmptyView()
        }
    }
}

struct ProgramPage: View {
    @Environment(AppModel.self) private var model
    let id: String

    var body: some View {
        if let program = model.program(id) {
            let running = model.otherGamesRunning.contains(id)
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    Button { model.page = .games } label: { Label(T("game.back"), systemImage: "chevron.left") }
                        .buttonStyle(LinkButtonStyle())
                    HStack(alignment: .top, spacing: Space.xl) {
                        Cover(name: program.name, hue: program.hue, appid: nil, art: nil, width: Size.heroCover.width, height: Size.heroCover.height)
                        VStack(alignment: .leading, spacing: Space.m) {
                            StatusBadge(compat: .untested)
                            Text(program.name).font(TypeStyle.largeTitle).foregroundStyle(Palette.textPrimary.color).accessibilityAddTraits(.isHeader)
                            HStack(spacing: Space.s) {
                                if running {
                                    Button(T("game.stop")) { model.stop(program) }.buttonStyle(PrimaryButtonStyle(large: true))
                                        .keyboardShortcut(".", modifiers: .command)
                                } else {
                                    Button(T("game.play")) { model.launch(.pin(bottle: program.bottle, id: program.pinID)) }
                                        .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
                                }
                                Menu(T("game.more")) {
                                    Button(T("game.menu.log")) { model.openLog(program.bottle, title: program.name) }
                                    Button(T("game.menu.bottle")) { model.page = .bottle(program.bottle) }
                                }
                                .fixedSize()
                            }
                            if running {
                                Text(T("game.stop.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                            }
                        }
                    }
                    HStack(alignment: .top, spacing: Space.l) {
                        Card {
                            SectionTitle(text: T("game.compat.title"))
                            Button(T("game.compat.report")) { model.reportResult(program) }.buttonStyle(SecondaryButtonStyle())
                        }
                        Card {
                            SectionTitle(text: T("game.details.title"))
                            InfoRow(label: T("game.details.bottle"), value: program.bottle)
                            if let game = model.upscalingGame(program), model.upscalingApplies(game) {
                                Divider().overlay(Palette.separator.color)
                                UpscalingSwitch(game: game, name: program.name, ready: true)
                            }
                        }
                        .frame(width: Size.sideColumn)
                    }
                }
                .padding(Space.xl)
            }
        } else {
            EmptyState(symbol: "questionmark", title: T("library.title"), message: "") { EmptyView() }
        }
    }
}

struct ProgramTile: View {
    @Environment(AppModel.self) private var model
    let program: LibraryProgram

    var body: some View {
        let line = model.otherGamesRunning.contains(program.id) ? T("cover.running") : T("cover.installed")
        Button { model.page = .program(program.id) } label: {
            VStack(alignment: .leading, spacing: Space.xs) {
                Cover(name: program.name, hue: program.hue, appid: nil, art: nil)
                Text(program.name).font(TypeStyle.headline).foregroundStyle(Palette.textPrimary.color).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                StatusBadge(compat: .untested, opensOnClick: false)
                Text(line).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
            }
            .frame(width: Size.coverWidth, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(T("ax.cover", program.name, Compat.untested.label, line))
    }
}
