import SwiftUI

struct SheetHeader: View {
    let title: String
    var body: some View {
        Text(title).font(TypeStyle.title).foregroundStyle(Palette.textPrimary.color)
            .accessibilityAddTraits(.isHeader)
    }
}

struct AddGameSheet: View {
    @Environment(Nav.self) private var nav
    let program: Bool

    var body: some View {
        SheetOver(width: Size.sheetWidthWide) { LibraryScreen(state: .loaded) } sheet: {
            VStack(alignment: .leading, spacing: Space.l) {
                SheetHeader(title: T("addGame.title"))
                Picker("", selection: .constant(program ? 1 : 0)) {
                    Text(T("addGame.tab.list")).tag(0)
                    Text(T("addGame.tab.program")).tag(1)
                }
                .pickerStyle(.segmented).labelsHidden()
                if program { programPane } else { listPane }
                HStack {
                    Spacer()
                    Button(T("addGame.cancel")) { nav.go("library.loaded") }.buttonStyle(SecondaryButtonStyle())
                        .keyboardShortcut(.cancelAction)
                    if program { Button(T("addGame.program.add")) { nav.go("library.loaded") }.buttonStyle(PrimaryButtonStyle()).disabled(true) }
                }
            }
            .padding(Space.xl)
        }
    }

    private var listPane: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            FieldMark(text: "co-op", symbol: "magnifyingglass")
            Text(T("addGame.search.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            VStack(spacing: 0) {
                row(Sample.game("harbor"), owned: true)
                Divider()
                row(Sample.game("tidepool"), owned: true)
                Divider()
                row(Sample.game("peaks"), owned: false)
                Divider()
                row(Sample.game("cs2"), owned: false)
                Divider()
                row(Sample.game("helldivers"), owned: false)
            }
            .background(RoundedRectangle(cornerRadius: Radius.l).fill(Palette.surface.color))
        }
    }

    private func row(_ g: Game, owned: Bool) -> some View {
        HStack(spacing: Space.m) {
            Cover(game: g, width: Size.listCover.width, height: Size.listCover.height, dimmed: g.compat == .notSupported)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(g.name).font(TypeStyle.headline)
                StatusBadge(compat: g.compat)
                antiCheatLine(g)
            }
            Spacer()
            if owned {
                Text(T("addGame.row.owned")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            } else if g.compat != .notSupported {
                Button(T("addGame.row.store")) {}.buttonStyle(SecondaryButtonStyle())
            }
            Image(systemName: "chevron.right").foregroundStyle(Palette.textSecondary.color)
        }
        .padding(Space.s)
        .contentShape(Rectangle())
        .onTapGesture { nav.go(g.compat == .notSupported ? "game.notSupported.none" : "addGame.game") }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private func antiCheatLine(_ g: Game) -> some View {
        switch g.antiCheat {
        case .none: if !T("addGame.row.anticheat.none").isEmpty { Text(T("addGame.row.anticheat.none")).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color) }
        case .user(let n): Text(T("addGame.row.anticheat.user", n)).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
        case .kernel(let n): Text(T("addGame.row.anticheat.kernel", n)).font(TypeStyle.caption).foregroundStyle(Palette.statusFails.color)
        }
    }

    private var programPane: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            BodyText(text: T("addGame.program.body"))
            VStack(spacing: Space.s) {
                Image(systemName: "doc.badge.plus").font(.system(size: Size.iconLarge * 0.7)).foregroundStyle(Palette.textSecondary.color)
                Button(T("addGame.program.choose")) {}.buttonStyle(SecondaryButtonStyle())
                Text(T("addGame.program.drop")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            }
            .frame(maxWidth: .infinity)
            .padding(Space.xl)
            .overlay(RoundedRectangle(cornerRadius: Radius.l).strokeBorder(Palette.separator.color, style: StrokeStyle(lineWidth: Stroke.hairline * 2, dash: [6, 4])))
            HStack {
                Text(T("addGame.program.bottle")).foregroundStyle(Palette.textSecondary.color)
                PopupMark(value: T("addGame.program.newBottle"))
            }
        }
    }
}

struct FriendsSheet: View {
    @Environment(Nav.self) private var nav
    var body: some View {
        SheetOver { GameScreen(game: Sample.game("lantern"), state: .ready) } sheet: {
            VStack(alignment: .leading, spacing: Space.l) {
                SheetHeader(title: T("friends.title"))
                ForEach(Array(["friends.s1", "friends.s2", "friends.s3", "friends.s4", "friends.s5"].enumerated()), id: \.offset) { i, key in
                    HStack(alignment: .top, spacing: Space.m) {
                        Text("\(i + 1)").font(TypeStyle.headline).foregroundStyle(Palette.onAccent.color)
                            .frame(width: Size.stepMarker, height: Size.stepMarker).background(Circle().fill(Palette.accentFill.color))
                        BodyText(text: T(key))
                    }
                }
                HStack { Spacer(); Button(T("friends.done")) { nav.go("game.ready") }.buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction) }
            }
            .padding(Space.xl)
        }
    }
}

enum SteamPageState { case running, off, missing, broken, repairing, untestedVersion, macSteam }

struct SteamScreen: View {
    @Environment(Nav.self) private var nav
    let state: SteamPageState

    var body: some View {
        MainShell(selected: .steam, steam: state == .missing ? .missing : (state == .running || state == .untestedVersion || state == .macSteam) ? .running : .off) {
            VStack(alignment: .leading, spacing: Space.l) {
                HStack(spacing: Space.m) {
                    Image(systemName: "gamecontroller.fill").font(.system(size: Size.iconLarge * 0.6)).foregroundStyle(Palette.accent.color)
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(T("steam.title")).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
                        Text(statusText).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                    Spacer()
                    actions
                }
                switch state {
                case .missing:
                    BodyText(text: T("steam.missing.body"))
                case .broken:
                    Banner(.error, title: T("steam.broken.title"), message: T("steam.broken.body")) {
                        Button(T("steam.repair")) { nav.go("steam.repairing") }.buttonStyle(PrimaryButtonStyle())
                    }
                case .repairing:
                    Card {
                        SectionTitle(text: T("steam.repairing"))
                        StepRow(title: T("steam.quit"), state: .done)
                        StepRow(title: T("setup.steam.step.fonts"), state: .done)
                        StepRow(title: T("setup.steam.step.firstStart"), state: .now)
                        ProgressBar(value: 0.55)
                    }
                case .untestedVersion:
                    Banner(.warning, title: T("steam.info.untested"))
                case .macSteam:
                    Banner(.warning, title: T("macSteam.warning")) {
                        Button(T("macSteam.quit")) { nav.go("steam.running") }.buttonStyle(SecondaryButtonStyle())
                    }
                default:
                    EmptyView()
                }
                if state != .missing {
                    Card {
                        InfoRow(label: T("steam.info.version"), value: "1765146321", mono: true)
                        if state != .untestedVersion {
                            Text(T("steam.info.tested", "2026-12-07")).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color).padding(.leading, 150 + Space.s)
                        }
                        InfoRow(label: T("steam.info.bottle"), value: "Steam")
                        InfoRow(label: T("steam.info.games"), value: "2")
                    }
                    Card {
                        HStack {
                            VStack(alignment: .leading, spacing: Space.xs) {
                                Text(T("steam.repair")).font(TypeStyle.headline)
                                Text(T("steam.repair.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                            }
                            Spacer()
                            Button(T("steam.repair")) { nav.go("steam.repairing") }.buttonStyle(SecondaryButtonStyle()).disabled(state == .repairing)
                        }
                    }
                }
                Spacer()
            }
            .padding(Space.xl)
        }
    }

    private var statusText: String {
        switch state {
        case .running, .untestedVersion, .macSteam: T("steam.status.running")
        case .missing: T("steam.status.missing")
        default: T("steam.status.off")
        }
    }

    @ViewBuilder private var actions: some View {
        switch state {
        case .missing: Button(T("steam.install")) { nav.go("setup.steam.installing") }.buttonStyle(PrimaryButtonStyle(large: true))
        case .running, .untestedVersion, .macSteam:
            Button(T("steam.quit")) { nav.go("steam.off") }.buttonStyle(SecondaryButtonStyle(large: true))
            Button(T("steam.open")) {}.buttonStyle(PrimaryButtonStyle(large: true))
        case .off, .broken: Button(T("steam.open")) { nav.go("steam.running") }.buttonStyle(PrimaryButtonStyle(large: true))
        case .repairing: EmptyView()
        }
    }
}

enum BottlesState { case list, empty }

struct BottlesScreen: View {
    @Environment(Nav.self) private var nav
    let state: BottlesState
    var body: some View {
        MainShell(selected: .bottles) {
            VStack(alignment: .leading, spacing: Space.l) {
                HStack {
                    Text(T("bottles.title")).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { nav.go("bottle.new") } label: { Label(T("bottles.new"), systemImage: "plus") }.buttonStyle(SecondaryButtonStyle())
                }
                BodyText(text: T("bottles.intro"), secondary: true)
                if state == .empty {
                    EmptyState(symbol: "shippingbox", title: T("bottles.empty.title"), message: T("bottles.empty.body")) { EmptyView() }
                } else {
                    VStack(spacing: 0) {
                        ForEach(Sample.bottles) { b in
                            Button { nav.go("bottle.detail") } label: {
                                HStack(spacing: Space.m) {
                                    Image(systemName: "shippingbox.fill").font(.system(size: Size.iconMedium)).foregroundStyle(Palette.accent.color)
                                    VStack(alignment: .leading, spacing: Space.xs) {
                                        Text(b.name).font(TypeStyle.headline)
                                        Text((b.programs.count == 1 ? T("bottles.row.one", b.size) : T("bottles.row", b.programs.count, b.size))).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(Palette.textSecondary.color)
                                }
                                .padding(Space.m).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if b.id != Sample.bottles.last?.id { Divider() }
                        }
                    }
                    .background(RoundedRectangle(cornerRadius: Radius.l).fill(Palette.surfaceRaised.color))
                    .overlay(RoundedRectangle(cornerRadius: Radius.l).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
                }
                Spacer()
            }
            .padding(Space.xl)
        }
    }
}

struct BottleDetail: View {
    @Environment(Nav.self) private var nav
    var body: some View {
        let b = Sample.bottles[0]
        MainShell(selected: .bottles) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    Button { nav.go("bottles.list") } label: { Label(T("bottles.title"), systemImage: "chevron.left") }.buttonStyle(LinkButtonStyle())
                    HStack {
                        Text(b.name).font(TypeStyle.largeTitle).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button(T("bottle.finder")) {}.buttonStyle(SecondaryButtonStyle())
                        Button(T("bottle.run")) {}.buttonStyle(SecondaryButtonStyle())
                    }
                    Card {
                        SectionTitle(text: T("bottle.programs"))
                        ForEach(b.programs, id: \.self) { p in
                            HStack { Image(systemName: "app.dashed"); Text(p).font(TypeStyle.body) }
                        }
                    }
                    Card {
                        SectionTitle(text: T("bottle.settings"))
                        HStack { Text(T("bottle.windows")).frame(width: Size.labelColumn, alignment: .leading).foregroundStyle(Palette.textSecondary.color); PopupMark(value: b.windows); Spacer() }
                        InfoRow(label: T("bottle.graphics"), value: T("bottle.graphics.auto"))
                        SwitchRow(label: T("bottle.retina"), hint: T("bottle.retina.hint"), on: false)
                        Divider()
                        InfoRow(label: T("bottle.engine"), value: "Tannin engine \(Sample.version)")
                        InfoRow(label: T("bottle.size"), value: b.size)
                        InfoRow(label: T("bottle.location"), value: "~/Library/Application Support/Tannin/bottles/Steam", mono: true)
                    }
                    HStack {
                        Spacer()
                        Button(T("bottle.delete")) { nav.go("bottle.deleteConfirm") }.buttonStyle(SecondaryButtonStyle(destructive: true))
                    }
                }
                .padding(Space.xl)
            }
        }
    }
}

struct DeleteBottleAlert: View {
    @Environment(Nav.self) private var nav
    var body: some View {
        SheetOver(width: Size.alertWidth) { BottleDetail() } sheet: {
            VStack(spacing: Space.m) {
                AppIcon(size: Size.iconLarge + Space.l)
                Text(T("bottle.delete.title", "Steam")).font(TypeStyle.headline).multilineTextAlignment(.center)
                Text(T("bottle.delete.body")).font(TypeStyle.callout).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                VStack(spacing: Space.s) {
                    Button(T("bottle.delete.confirm")) { nav.go("bottles.list") }.buttonStyle(SecondaryButtonStyle(destructive: true)).frame(maxWidth: .infinity)
                    Button(T("bottle.delete.cancel")) { nav.go("bottle.detail") }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                }
            }
            .padding(Space.l)
        }
    }
}

struct NewBottleSheet: View {
    @Environment(Nav.self) private var nav
    let creating: Bool
    var body: some View {
        SheetOver(width: Size.sheetWidthSmall) { BottlesScreen(state: .list) } sheet: {
            VStack(alignment: .leading, spacing: Space.l) {
                SheetHeader(title: T("bottle.new.title"))
                HStack { Text(T("bottle.new.name")).frame(width: Size.labelColumn, alignment: .leading); FieldMark(text: "Map editor") }
                HStack { Text(T("bottle.new.windows")).frame(width: Size.labelColumn, alignment: .leading); PopupMark(value: "Windows 10"); Spacer() }
                if creating {
                    HStack(spacing: Space.s) { ProgressView().controlSize(.small); Text(T("bottle.new.creating")).font(TypeStyle.callout) }
                }
                HStack {
                    Spacer()
                    Button(T("addGame.cancel")) { nav.go("bottles.list") }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                    Button(T("bottle.new.create")) { nav.go("bottle.creating") }.buttonStyle(PrimaryButtonStyle()).disabled(creating)
                }
            }
            .padding(Space.xl)
        }
    }
}

struct LogSheet: View {
    @Environment(Nav.self) private var nav
    var body: some View {
        SheetOver(width: Size.sheetWidthLog) { GameScreen(game: Sample.game("lantern"), state: .crashed) } sheet: {
            VStack(alignment: .leading, spacing: Space.m) {
                SheetHeader(title: T("log.title", "Lantern Rift"))
                ScrollView {
                    Text(Sample.logLines).font(TypeStyle.mono).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(Space.m)
                }
                .frame(height: Size.logHeight)
                .background(RoundedRectangle(cornerRadius: Radius.m).fill(Palette.surface.color))
                Text(T("log.report.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button(T("log.copy")) {}.buttonStyle(SecondaryButtonStyle())
                    Button(T("log.save")) {}.buttonStyle(SecondaryButtonStyle())
                    Spacer()
                    Button(T("log.report")) {}.buttonStyle(SecondaryButtonStyle())
                    Button(T("log.close")) { nav.go("game.crashed") }.buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction)
                }
            }
            .padding(Space.xl)
        }
    }
}

enum UpdateState { case available, waitingForGame, failed }

struct UpdateWindow: View {
    @Environment(Nav.self) private var nav
    let state: UpdateState
    var body: some View {
        WindowFrame {
            HStack(alignment: .top, spacing: Space.l) {
                AppIcon(size: 64)
                VStack(alignment: .leading, spacing: Space.m) {
                    if state == .failed {
                        Text(T("update.failed.title")).font(TypeStyle.headline)
                        BodyText(text: T("update.failed.body"))
                        HStack { Spacer(); Button(T("log.close")) {}.buttonStyle(SecondaryButtonStyle()); Button(T("update.failed.web")) {}.buttonStyle(PrimaryButtonStyle()) }
                    } else {
                        Text(T("update.app.title")).font(TypeStyle.headline)
                        BodyText(text: T("update.app.body", Sample.newVersion))
                        Text(T("update.app.notes")).font(TypeStyle.headline)
                        Text("- Steam installs with the fonts of the new Steam client.\n- The game list has 40 new tested games.")
                            .font(TypeStyle.body).frame(maxWidth: .infinity, alignment: .leading).padding(Space.m)
                            .background(RoundedRectangle(cornerRadius: Radius.m).fill(Palette.surfaceRaised.color))
                        if state == .waitingForGame { Banner(.info, title: T("update.app.wait")) }
                        HStack(spacing: Space.s) { SwitchMark(on: true); Text(T("update.app.auto")).font(TypeStyle.callout) }
                        HStack {
                            Button(T("update.app.skip")) {}.buttonStyle(SecondaryButtonStyle())
                            Spacer()
                            Button(T("update.app.later")) {}.buttonStyle(SecondaryButtonStyle())
                            Button(T("update.app.install")) {}.buttonStyle(PrimaryButtonStyle()).disabled(state == .waitingForGame)
                        }
                    }
                }
            }
            .padding(Space.xl)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct EngineUpdateBanner: View {
    @Environment(Nav.self) private var nav
    let installing: Bool
    var body: some View {
        LibraryScreenWithBanner(banner: AnyView(
            Group {
                if installing {
                    Banner(.info, title: T("update.engine.installing")) { ProgressBar(value: 0.3).frame(width: Size.inlineProgress) }
                } else {
                    Banner(.info, title: T("update.engine.banner")) {
                        Button(T("update.engine.install")) { nav.go("update.engine.installing") }.buttonStyle(SecondaryButtonStyle())
                    }
                }
            }
        ))
    }
}

struct LibraryScreenWithBanner: View {
    let banner: AnyView
    var body: some View {
        MainShell(selected: .games, banner: banner) {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: Size.coverWidth, maximum: Size.coverWidth), spacing: Space.l)], alignment: .leading, spacing: Space.xl) {
                    ForEach(Sample.games.prefix(6)) { g in
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Cover(game: g, dimmed: g.compat == .notSupported)
                            Text(g.name).font(TypeStyle.headline).lineLimit(1)
                            StatusBadge(compat: g.compat)
                        }
                    }
                }
                .padding(Space.xl)
            }
        }
    }
}

enum SettingsPane: String { case general, engine, updates, advanced }

struct SettingsWindow: View {
    @Environment(Nav.self) private var nav
    let pane: SettingsPane

    var body: some View {
        WindowFrame(title: title) {
            VStack(spacing: 0) {
                HStack(spacing: Space.l) {
                    tab(.general, "gearshape", T("settings.general"))
                    tab(.engine, "cpu", T("settings.engine"))
                    tab(.updates, "arrow.triangle.2.circlepath", T("settings.updates"))
                    tab(.advanced, "wrench.and.screwdriver", T("settings.advanced"))
                }
                .padding(.vertical, Space.s)
                Divider()
                VStack(alignment: .leading, spacing: Space.l) {
                    switch pane {
                    case .general:
                        SwitchRow(label: T("settings.general.showUnsupported"), on: true)
                        SwitchRow(label: T("settings.general.startSteam"), on: true)
                        SwitchRow(label: T("settings.general.quitSteam"), on: false)
                    case .engine:
                        InfoRow(label: T("settings.engine.installed"), value: "Tannin engine \(Sample.version)")
                        InfoRow(label: "", value: T("settings.engine.contents"))
                        HStack { Button(T("settings.engine.redownload")) {}.buttonStyle(SecondaryButtonStyle()); Button(T("settings.engine.sources")) {}.buttonStyle(LinkButtonStyle()) }
                    case .updates:
                        SwitchRow(label: T("settings.updates.auto"), on: true)
                        SwitchRow(label: T("settings.updates.data"), on: true)
                        HStack {
                            Button(T("settings.updates.check")) { nav.go("update.app") }.buttonStyle(SecondaryButtonStyle())
                            Text(T("settings.updates.last", "today at 09:00")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                        }
                        Text(T("settings.updates.list", "2026-12-07")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    case .advanced:
                        SwitchRow(label: T("settings.advanced.debug"), hint: T("settings.advanced.debug.hint"), on: false)
                        HStack { Button(T("settings.advanced.logs")) {}.buttonStyle(SecondaryButtonStyle()); Button(T("settings.advanced.setup")) { nav.go("setup.welcome") }.buttonStyle(SecondaryButtonStyle()) }
                    }
                    Spacer()
                }
                .padding(Space.xl)
            }
        }
    }

    private var title: String {
        switch pane {
        case .general: T("settings.general")
        case .engine: T("settings.engine")
        case .updates: T("settings.updates")
        case .advanced: T("settings.advanced")
        }
    }

    private func tab(_ p: SettingsPane, _ symbol: String, _ label: String) -> some View {
        Button { nav.go("settings.\(p.rawValue)") } label: {
            VStack(spacing: Space.xxs) {
                Image(systemName: symbol).font(TypeStyle.bannerSymbol)
                Text(label).font(TypeStyle.caption)
            }
            .foregroundStyle(p == pane ? Palette.accent.color : Palette.textSecondary.color)
            .frame(width: 72, height: 44)
            .background(RoundedRectangle(cornerRadius: Radius.m).fill(p == pane ? Palette.accent.color.opacity(0.12) : .clear))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(p == pane ? .isSelected : [])
    }
}
