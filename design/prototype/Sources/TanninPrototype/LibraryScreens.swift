import SwiftUI

enum LibraryState { case empty, loading, loaded, installed, error, noResults }

struct LibraryScreen: View {
    @Environment(Nav.self) private var nav
    let state: LibraryState

    var body: some View {
        MainShell(selected: state == .installed ? .installed : .games,
                  steam: state == .empty ? .missing : state == .error ? .off : .running,
                  search: state == .noResults ? "Valorant" : nil,
                  banner: state == .error ? AnyView(errorBanner) : nil) {
            switch state {
            case .empty:
                EmptyState(symbol: "gamecontroller", title: T("library.empty.title"), message: T("library.empty.body")) {
                    Button(T("library.empty.addProgram")) { nav.go("addGame.program") }.buttonStyle(SecondaryButtonStyle(large: true))
                    Button(T("library.empty.installSteam")) { nav.go("setup.steam.installing") }.buttonStyle(PrimaryButtonStyle(large: true))
                }
            case .noResults:
                EmptyState(symbol: "magnifyingglass", title: T("library.search.none", "Valorant"), message: T("library.search.hint")) {
                    Button(T("library.search.add")) { nav.go("addGame.list") }.buttonStyle(SecondaryButtonStyle(large: true))
                }
            case .loading:
                grid(loading: true, games: [])
            case .loaded, .error:
                grid(loading: false, games: Sample.games.filter { $0.compat != .notSupported || state == .loaded })
            case .installed:
                grid(loading: false, games: Sample.games.filter { $0.install == .installed })
            }
        }
    }

    private var errorBanner: some View {
        Banner(.error, title: T("library.error.title"), message: T("library.error.body")) {
            Button(T("library.error.openSteam")) { nav.go("steam.running") }.buttonStyle(SecondaryButtonStyle())
        }
    }

    private func grid(loading: Bool, games: [Game]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Text(state == .installed ? T("library.installed.title") : T("library.title")).font(TypeStyle.title)
                        .accessibilityAddTraits(.isHeader)
                    if loading {
                        ProgressView().controlSize(.small)
                        Text(T("library.loading")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    } else {
                        Text((games.count == 1 ? T("library.count.one") : T("library.count", games.count))).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: Size.coverWidth, maximum: Size.coverWidth), spacing: Space.l, alignment: .top)], alignment: .leading, spacing: Space.xl) {
                    if loading {
                        ForEach(0..<8, id: \.self) { _ in placeholder }
                    } else {
                        ForEach(games) { tile($0) }
                    }
                }
            }
            .padding(Space.xl)
        }
    }

    private var placeholder: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            RoundedRectangle(cornerRadius: Radius.l).fill(Palette.separator.color.opacity(0.6)).frame(width: Size.coverWidth, height: Size.coverHeight)
            RoundedRectangle(cornerRadius: Radius.s).fill(Palette.separator.color.opacity(0.6)).frame(width: 110, height: 12)
            RoundedRectangle(cornerRadius: Radius.s).fill(Palette.separator.color.opacity(0.6)).frame(width: 70, height: 10)
        }
        .accessibilityHidden(true)
    }

    private func tile(_ g: Game) -> some View {
        Button { nav.go(target(g)) } label: {
            VStack(alignment: .leading, spacing: Space.xs) {
                Cover(game: g, dimmed: g.compat == .notSupported)
                Text(g.name).font(TypeStyle.headline).foregroundStyle(Palette.textPrimary.color).lineLimit(1)
                StatusBadge(compat: g.compat)
                Text(installText(g)).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
            }
            .frame(width: Size.coverWidth, alignment: .leading)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(T("ax.cover", g.name, g.compat.label, installText(g)))
    }

    private func installText(_ g: Game) -> String {
        switch g.install {
        case .installed: T("cover.installed")
        case .notInstalled: T("cover.notInstalled")
        case .installing(let p): T("cover.installing", p)
        case .running: T("cover.running")
        }
    }

    private func target(_ g: Game) -> String {
        switch g.id {
        case "lantern": "game.ready"
        case "tidepool": "game.issues"
        case "courier", "cs2": "game.untested"
        case "moss": "game.fails"
        case "rust": "game.notSupported.other"
        case "helldivers": "game.notSupported.none"
        default: "game.notInstalled"
        }
    }
}

enum GameState { case notInstalled, installing, ready, starting, running, runningWithFriends, crashed, issues, untested, fails, notSupported }

struct GameScreen: View {
    @Environment(Nav.self) private var nav
    let game: Game
    let state: GameState
    var owned = true

    var body: some View {
        MainShell(selected: .games) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    Button { nav.go(owned ? "library.loaded" : "addGame.list") } label: { Label(owned ? T("game.back") : T("game.store.back"), systemImage: "chevron.left") }
                        .buttonStyle(LinkButtonStyle())
                    header
                    if state == .crashed {
                        Banner(.error, title: T("game.crashed.title", game.name), message: T("game.crashed.body", "37 minutes")) {
                            Button(T("game.crashed.log")) { nav.go("log.sheet") }.buttonStyle(SecondaryButtonStyle())
                            Button(T("game.crashed.again")) { nav.go("game.starting") }.buttonStyle(SecondaryButtonStyle())
                        }
                    }
                    HStack(alignment: .top, spacing: Space.l) {
                        VStack(spacing: Space.l) {
                            compatCard
                            if state != .notSupported && owned { friendsCard }
                        }
                        if state == .notSupported { otherWaysCard } else { detailsCard.frame(width: Size.sideColumn) }
                    }
                }
                .padding(Space.xl)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Space.xl) {
            Cover(game: game, width: Size.heroCover.width, height: Size.heroCover.height, dimmed: state == .notSupported)
            VStack(alignment: .leading, spacing: Space.m) {
                StatusBadge(compat: game.compat)
                Text(game.name).font(TypeStyle.largeTitle).foregroundStyle(Palette.textPrimary.color)
                    .accessibilityAddTraits(.isHeader)
                actions
            }
            Spacer()
        }
    }

    @ViewBuilder private var actions: some View {
        if !owned && state != .notSupported {
            Button { } label: { Label(T("addGame.row.store"), systemImage: "cart") }
                .buttonStyle(PrimaryButtonStyle(large: true))
            Text(T("game.store.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).frame(maxWidth: 420, alignment: .leading)
        } else {
        switch state {
        case .notInstalled, .issues, .untested:
            HStack(spacing: Space.s) {
                Button { nav.go("game.installing") } label: { Label(T("game.install"), systemImage: "arrow.down.circle") }
                    .buttonStyle(PrimaryButtonStyle(large: true))
                moreButton
            }
            Text(T("game.install.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).frame(maxWidth: 420, alignment: .leading)
        case .fails:
            HStack(spacing: Space.s) {
                Button(T("game.fails.install")) { nav.go("game.installing") }.buttonStyle(SecondaryButtonStyle(large: true))
                moreButton
            }
        case .installing:
            VStack(alignment: .leading, spacing: Space.s) {
                ProgressBar(value: 0.64).frame(width: Size.inlineProgress)
                Text(T("game.installing", "5.6 GB", "8.7 GB")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).monospacedDigit()
                Button(T("game.installing.show")) {}.buttonStyle(SecondaryButtonStyle())
            }
            .accessibilityElement(children: .combine)
        case .ready, .crashed:
            HStack(spacing: Space.s) {
                Button { nav.go("game.starting") } label: { Label(T("game.play"), systemImage: "play.fill") }
                    .buttonStyle(PrimaryButtonStyle(large: true))
                    .keyboardShortcut(.defaultAction)
                moreButton
            }
        case .starting:
            HStack(spacing: Space.s) {
                ProgressView().controlSize(.small)
                VStack(alignment: .leading, spacing: 0) {
                    Text(T("game.starting")).font(TypeStyle.headline)
                    Text(T("game.starting.detail")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
            }
            .frame(minHeight: Size.buttonHeightLarge)
        case .running, .runningWithFriends:
            HStack(spacing: Space.s) {
                Button { nav.go("game.crashed") } label: { Label(T("game.stop"), systemImage: "stop.fill") }
                    .buttonStyle(SecondaryButtonStyle(large: true))
                Text(state == .runningWithFriends ? T("game.running.friends", "20:14") : T("game.running", "20:14")).font(TypeStyle.callout).foregroundStyle(Palette.statusInfo.color)
                moreButton
            }
            Text(T("game.stop.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
        case .notSupported:
            EmptyView()
        }
        }
    }

    private var moreButton: some View {
        Menu {
            Button(T("game.menu.files")) {}
            Button(T("game.menu.log")) { nav.go("log.sheet") }
            Button(T("game.menu.bottle")) { nav.go("bottle.detail") }
            Button(T("game.menu.store")) {}
            Divider()
            Button(T("game.menu.report")) {}
            Button(T("game.menu.uninstall")) {}
        } label: {
            Image(systemName: "ellipsis")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .frame(width: Size.buttonHeightLarge, height: Size.buttonHeightLarge)
        .background(RoundedRectangle(cornerRadius: Radius.m).fill(Palette.surfaceRaised.color))
        .overlay(RoundedRectangle(cornerRadius: Radius.m).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
        .accessibilityLabel(T("game.more"))
    }

    private var compatCard: some View {
        Card {
            SectionTitle(text: state == .notSupported ? T("game.notSupported.title") : T("game.compat.title"))
            switch game.compat {
            case .works:
                BodyText(text: T("game.compat.works"))
                lastTest
            case .issues:
                BodyText(text: T("game.compat.issues"))
                ForEach(game.issues, id: \.self) { i in
                    HStack(alignment: .top, spacing: Space.s) {
                        Image(systemName: "exclamationmark.circle").foregroundStyle(Palette.statusIssues.color)
                        BodyText(text: i)
                    }
                }
                lastTest
            case .fails:
                BodyText(text: T("game.compat.fails"))
                if let f = game.failText { BodyText(text: f, secondary: true) }
                lastTest
            case .untested:
                BodyText(text: T("game.compat.untested"))
                Button(T("game.compat.report")) {}.buttonStyle(LinkButtonStyle())
            case .notSupported:
                if case .kernel(let name) = game.antiCheat { BodyText(text: T("game.notSupported.body", game.name, name)) }
            }
            Divider()
            HStack(alignment: .firstTextBaseline) {
                Text(T("game.anticheat.title")).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color).frame(width: Size.labelColumn, alignment: .leading)
                switch game.antiCheat {
                case .none: BodyText(text: T("game.anticheat.none"))
                case .user(let n): BodyText(text: T("game.anticheat.user", n))
                case .kernel(let n): Text(T("game.anticheat.kernel", n)).font(TypeStyle.body).foregroundStyle(Palette.statusFails.color)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var lastTest: some View {
        Text(T("game.compat.lastTest", Sample.testDate, Sample.testMac, Sample.version)).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
    }

    private var friendsCard: some View {
        Card {
            SectionTitle(text: T("game.online.title"))
            switch state {
            case .running:
                BodyText(text: T("game.online.solo"))
            case .runningWithFriends:
                BodyText(text: T("game.online.running"))
                Button { } label: { Label(T("game.online.friends"), systemImage: "person.2") }.buttonStyle(SecondaryButtonStyle())
                BodyText(text: T("game.online.stuck"), secondary: true)
            default:
                BodyText(text: T("game.online.body"))
                HStack(spacing: Space.s) {
                    if owned && (state == .ready || state == .crashed) {
                        Button { nav.go("game.withFriends") } label: { Label(T("game.online.play"), systemImage: "play") }.buttonStyle(SecondaryButtonStyle())
                    }
                    Button { } label: { Label(T("game.online.friends"), systemImage: "person.2") }.buttonStyle(SecondaryButtonStyle())
                    Button(T("game.online.guide")) { nav.go("friends.sheet") }.buttonStyle(LinkButtonStyle())
                }
            }
        }
    }

    private var detailsCard: some View {
        Card {
            SectionTitle(text: T("game.details.title"))
            InfoRow(label: T("game.details.store"), value: "Steam \(game.appID)", mono: false)
            if owned {
                InfoRow(label: T("game.details.size"), value: game.sizeGB)
                InfoRow(label: T("game.details.bottle"), value: "Steam")
            }
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(T("game.details.graphics")).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color)
                BodyText(text: T("game.details.graphics.value", game.layer, game.direct3D))
            }
        }
    }

    private var otherWaysCard: some View {
        Card {
            SectionTitle(text: T("game.notSupported.other"))
            if game.macVersion {
                HStack(alignment: .top, spacing: Space.s) { Image(systemName: "laptopcomputer"); BodyText(text: T("game.notSupported.mac", game.name)) }
            }
            if game.geforceNow {
                HStack(alignment: .top, spacing: Space.s) { Image(systemName: "cloud"); BodyText(text: T("game.notSupported.stream", game.name)) }
            }
            if !game.macVersion && !game.geforceNow {
                BodyText(text: T("game.notSupported.none"), secondary: true)
            }
        }
        .frame(width: Size.inlineProgress)
    }
}
