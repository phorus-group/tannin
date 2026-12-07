import SwiftUI

@Observable final class Nav {
    var current: String = "setup.welcome"
    func go(_ id: String) { current = id }
}

struct TrafficLights: View {
    var body: some View {
        HStack(spacing: Space.s) {
            Circle().fill(Color(nsColor: NSColor(hex: 0xFF5F57)))
            Circle().fill(Color(nsColor: NSColor(hex: 0xFEBC2E)))
            Circle().fill(Color(nsColor: NSColor(hex: 0x28C840)))
        }
        .frame(width: 52, height: 12)
        .accessibilityHidden(true)
    }
}

struct WindowFrame<Content: View>: View {
    var title: String? = nil
    let content: Content
    init(title: String? = nil, @ViewBuilder content: () -> Content) { self.title = title; self.content = content() }
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if let title { Text(title).font(TypeStyle.headline).foregroundStyle(Palette.textPrimary.color) }
                HStack { TrafficLights(); Spacer() }.padding(.horizontal, Space.l)
            }
            .frame(height: 38)
            .background(Palette.surface.color)
            Divider().overlay(Palette.separator.color)
            content
        }
        .background(Palette.surface.color)
    }
}

enum SidebarItem: String { case games, installed, steam, bottles }

enum SteamSidebarState { case running, off, missing }

struct MainShell<Content: View>: View {
    @Environment(Nav.self) private var nav
    let selected: SidebarItem
    var steam: SteamSidebarState = .running
    var search: String? = nil
    var banner: AnyView? = nil
    let content: Content

    init(selected: SidebarItem, steam: SteamSidebarState = .running, search: String? = nil, banner: AnyView? = nil, @ViewBuilder content: () -> Content) {
        self.selected = selected; self.steam = steam; self.search = search; self.banner = banner; self.content = content()
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider().overlay(Palette.separator.color)
            VStack(spacing: 0) {
                toolbar
                if let banner { banner.padding(.horizontal, Space.xl).padding(.top, Space.m) }
                content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .background(Palette.surface.color)
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            TrafficLights().padding(.leading, Space.l).padding(.top, Space.m + 1).padding(.bottom, Space.l)
            sectionHeader(T("sidebar.section.library"))
            row(.games, "square.grid.2x2", T("sidebar.games"), nil, target: "library.loaded")
            row(.installed, "arrow.down.circle", T("sidebar.installed"), nil, target: "library.installed")
            sectionHeader(T("sidebar.section.stores")).padding(.top, Space.m)
            row(.steam, "gamecontroller", T("sidebar.steam"), steamSub, target: steam == .missing ? "steam.missing" : steam == .running ? "steam.running" : "steam.off")
            sectionHeader(T("sidebar.section.manage")).padding(.top, Space.m)
            row(.bottles, "shippingbox", T("sidebar.bottles"), nil, target: "bottles.list")
            Spacer()
        }
        .frame(width: Size.sidebarWidth)
        .background(Palette.sidebar.color)
    }

    private var steamSub: String {
        switch steam {
        case .running: T("sidebar.steam.running")
        case .off: T("sidebar.steam.off")
        case .missing: T("sidebar.steam.missing")
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text).font(TypeStyle.caption.weight(.semibold)).foregroundStyle(Palette.textSecondary.color)
            .padding(.horizontal, Space.l).padding(.bottom, Space.xxs)
            .accessibilityAddTraits(.isHeader)
    }

    private func row(_ item: SidebarItem, _ symbol: String, _ title: String, _ sub: String?, target: String) -> some View {
        let isOn = item == selected
        return Button { nav.go(target) } label: {
            HStack(spacing: Space.s) {
                Image(systemName: symbol).frame(width: Size.iconMedium).foregroundStyle(isOn ? Palette.accent.color : Palette.textSecondary.color)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(TypeStyle.body).foregroundStyle(Palette.textPrimary.color)
                    if let sub {
                        HStack(spacing: Space.xs) {
                            Circle().fill(steam == .running ? Palette.statusWorks.color : Palette.statusUntested.color).frame(width: Size.statusDot, height: Size.statusDot)
                            Text(sub).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
                        }
                    }
                }
                Spacer()
            }
            .padding(.horizontal, Space.s)
            .padding(.vertical, Space.xs + 1)
            .background(RoundedRectangle(cornerRadius: Radius.m).fill(isOn ? Palette.accent.color.opacity(0.14) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Space.s)
        .accessibilityLabel(sub.map { "\(title), \($0)" } ?? title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var toolbar: some View {
        HStack(spacing: Space.s) {
            Spacer()
            Button { nav.go("addGame.list") } label: { Label(T("toolbar.addGame"), systemImage: "plus") }
                .buttonStyle(SecondaryButtonStyle())
            FieldMark(text: search ?? T("toolbar.search"), placeholder: search == nil, symbol: "magnifyingglass").frame(width: Size.searchField)
        }
        .padding(.horizontal, Space.l)
        .frame(height: Size.toolbarHeight)
    }
}

struct SheetOver<Back: View, Sheet: View>: View {
    let back: Back
    let sheet: Sheet
    var width: CGFloat = Size.sheetWidth
    init(width: CGFloat = Size.sheetWidth, @ViewBuilder back: () -> Back, @ViewBuilder sheet: () -> Sheet) {
        self.width = width; self.back = back(); self.sheet = sheet()
    }
    var body: some View {
        ZStack(alignment: .top) {
            back.allowsHitTesting(false)
            Color.black.opacity(0.25)
            sheet
                .frame(width: width)
                .background(RoundedRectangle(cornerRadius: Radius.l).fill(Palette.surfaceRaised.color))
                .overlay(RoundedRectangle(cornerRadius: Radius.l).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
                .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
                .padding(.top, 60)
        }
    }
}
