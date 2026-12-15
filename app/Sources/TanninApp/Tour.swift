import AppKit
import SwiftUI
import TanninKit

enum SettingsTab: Hashable {
    case general, graphics, engine, updates, advanced
}

extension AppModel {
    var tourInSettings: Bool { tour?.current == .menuBar || tour?.current == .macApps }

    func startTour() {
        tour = GuidedTour(hasPlayableGame: !menuBarInstalled.isEmpty, steamInstalled: steamBottle != nil)
        showTourStop()
    }

    func tourNext(defaults: UserDefaults = AppDefaults.standard) {
        guard var tour else { return }
        if tour.next() {
            self.tour = tour
            showTourStop()
        } else {
            endTour(defaults: defaults)
        }
    }

    func tourBack() {
        tour?.back()
        showTourStop()
    }

    func endTour(defaults: UserDefaults = AppDefaults.standard) {
        defaults.set(true, forKey: GuidedTour.shownKey)
        tour = nil
        page = .games
    }

    private func showTourStop() {
        guard let stop = tour?.current else { return }
        search = ""
        switch stop {
        case .library, .addGame: page = .games
        case .play: if let game = menuBarInstalled.first { page = .game(game.appid) }
        case .steam: page = .steam
        case .bottles: page = .bottles
        case .menuBar, .macApps: settingsTab = .general
        }
    }
}

extension TourStop {
    var titleKey: String { "tour.\(rawValue).title" }

    func bodyKey(steamInstalled: Bool) -> String {
        self == .steam && !steamInstalled ? "tour.steam.missing" : "tour.\(rawValue).body"
    }
}

let tourDimOpacity = 0.6

final class TourAnchorView: NSView {
    let stop: TourStop

    init(stop: TourStop) {
        self.stop = stop
        super.init(frame: .zero)
        TourAnchors.add(self)
    }

    required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    var frameInWindow: CGRect? {
        guard let window, !isHiddenOrHasHiddenAncestor else { return nil }
        var rect = convert(bounds, to: nil)
        var view = superview
        while let clip = view {
            if clip is NSClipView { rect = rect.intersection(clip.convert(clip.bounds, to: nil)) }
            view = clip.superview
        }
        rect = rect.intersection(CGRect(origin: .zero, size: window.frame.size))
        return rect.isEmpty ? nil : rect
    }
}

@MainActor
enum TourAnchors {
    private final class Box { weak var view: TourAnchorView?; init(_ v: TourAnchorView) { view = v } }
    private static var boxes: [Box] = []

    static func add(_ view: TourAnchorView) {
        boxes.removeAll { $0.view == nil }
        boxes.append(Box(view))
    }

    static func views(for stop: TourStop) -> [TourAnchorView] {
        boxes.compactMap(\.view).filter { $0.stop == stop && $0.window?.isVisible == true }
    }
}

struct TourAnchor: NSViewRepresentable {
    let stop: TourStop
    func makeNSView(context: Context) -> TourAnchorView { TourAnchorView(stop: stop) }
    func updateNSView(_ view: TourAnchorView, context: Context) {}
}

extension View {
    func tourAnchor(_ stop: TourStop) -> some View { background(TourAnchor(stop: stop)) }
}

@MainActor @Observable
final class TourLayout {
    var targets: [CGRect] = []
    var size: CGSize = .zero
}

private final class TourPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class TourController {
    static let shared = TourController()

    var openSettings: (() -> Void)?
    private weak var model: AppModel?
    private var panel: TourPanel?
    private let layout = TourLayout()
    private var timer: Timer?
    private var monitor: Any?
    private var openedSettings = false

    func follow(_ model: AppModel) {
        self.model = model
        guard model.tour != nil, timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            MainActor.assumeIsolated { TourController.shared.tick() }
        }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated { TourController.shared.key(event) } ? nil : event
        }
        tick()
    }

    private static var mainWindow: NSWindow? {
        NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true && $0.isVisible }
    }

    private static var settingsWindow: NSWindow? {
        NSApp.windows.first { $0.identifier?.rawValue.contains("Settings") == true && $0.isVisible }
    }

    private func tick() {
        guard let model, let tour = model.tour else { stop(); return }
        if model.tourInSettings {
            if Self.settingsWindow == nil, !openedSettings { openSettings?() }
            openedSettings = true
        } else if openedSettings {
            Self.settingsWindow?.close()
            openedSettings = false
        }
        let anchors = TourAnchors.views(for: tour.current)
        let host = anchors.first?.window ?? (model.tourInSettings ? Self.settingsWindow : Self.mainWindow)
        guard let host else { panel?.orderOut(nil); return }
        let targets = anchors.filter { $0.window === host }.compactMap(\.frameInWindow).map {
            CGRect(x: $0.minX, y: host.frame.height - $0.maxY, width: $0.width, height: $0.height)
        }
        .sorted { ($0.minY, $0.minX) < ($1.minY, $1.minX) }
        if model.tourInSettings && targets.isEmpty { return }
        let panel = panel ?? makePanel()
        if panel.parent !== host {
            panel.parent?.removeChildWindow(panel)
            host.addChildWindow(panel, ordered: .above)
        }
        if panel.frame != host.frame { panel.setFrame(host.frame, display: true) }
        if layout.size != host.frame.size { layout.size = host.frame.size }
        if layout.targets != targets { layout.targets = targets }
        if !panel.isVisible { panel.orderFront(nil) }
    }

    private func makePanel() -> TourPanel {
        let panel = TourPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: TourOverlay(layout: layout).environment(model!))
        self.panel = panel
        return panel
    }

    private func key(_ event: NSEvent) -> Bool {
        guard let model, model.tour != nil, event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return false }
        switch event.keyCode {
        case 53: model.endTour()
        case 123: model.tourBack()
        case 124, 36, 76: model.tourNext()
        default: return false
        }
        return true
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if let panel {
            panel.parent?.removeChildWindow(panel)
            panel.orderOut(nil)
        }
        panel = nil
        openedSettings = false
    }
}

private struct TourDim: Shape {
    let holes: [CGRect]

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        for hole in holes { path.addRoundedRect(in: hole, cornerSize: CGSize(width: Radius.l, height: Radius.l)) }
        return path
    }
}

private struct TourArrow: Shape {
    let side: TourCardSide

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch side {
        case .below:
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY)); path.addLine(to: CGPoint(x: rect.midX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .above:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY)); path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        case .trailing:
            path.move(to: CGPoint(x: rect.maxX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.minX, y: rect.midY)); path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .leading:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY)); path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        case .centered:
            break
        }
        return path
    }
}

struct TourOverlay: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let layout: TourLayout
    @State private var cardSize = CGSize(width: Size.tourCard, height: Size.tourCard / 2)

    var body: some View {
        let inside = CGRect(origin: .zero, size: layout.size).insetBy(dx: Space.xs, dy: Space.xs)
        let holes = layout.targets.map { $0.insetBy(dx: -Space.s, dy: -Space.s).intersection(inside) }.filter { !$0.isNull }
        let around = holes.first
        let place = TourPlacement.place(card: cardSize, around: around, in: layout.size, gap: Space.m, margin: Space.l)
        ZStack(alignment: .topLeading) {
            TourDim(holes: holes)
                .fill(Color.black.opacity(tourDimOpacity), style: FillStyle(eoFill: true))
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
            if let tour = model.tour {
                card(tour)
                    .onGeometryChange(for: CGSize.self) { $0.size } action: { cardSize = $0 }
                    .overlay(alignment: .topLeading) { arrow(place, around: around) }
                    .offset(x: place.origin.x, y: place.origin.y)
            }
        }
        .frame(width: layout.size.width, height: layout.size.height, alignment: .topLeading)
        .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: layout.targets)
        .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: model.tour)
    }

    private func card(_ tour: GuidedTour) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(T("tour.progress", tour.index + 1, tour.stops.count)).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
            Text(T(tour.current.titleKey)).font(TypeStyle.headline).foregroundStyle(Palette.textPrimary.color).accessibilityAddTraits(.isHeader)
            let body = T(tour.current.bodyKey(steamInstalled: model.steamBottle != nil))
            if !body.isEmpty {
                Text(body).font(TypeStyle.body).foregroundStyle(Palette.textPrimary.color)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: Space.s) {
                if !tour.isLast { Button(T("tour.skip")) { model.endTour() }.buttonStyle(LinkButtonStyle()) }
                Spacer(minLength: Space.s)
                if !tour.isFirst { Button(T("tour.back")) { model.tourBack() }.buttonStyle(SecondaryButtonStyle()) }
                Button(tour.isLast ? T("tour.done") : T("tour.next")) { model.tourNext() }.buttonStyle(PrimaryButtonStyle())
            }
            .padding(.top, Space.xs)
        }
        .padding(Space.l)
        .frame(width: Size.tourCard, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.l).fill(Palette.surfaceRaised.color))
        .overlay(RoundedRectangle(cornerRadius: Radius.l).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
        .shadow(radius: Space.l)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private func arrow(_ place: TourPlacement, around: CGRect?) -> some View {
        if let around, place.side != .centered {
            let size = Space.s
            let along: CGFloat = place.side == .below || place.side == .above
                ? min(max(around.midX - place.origin.x, Radius.l + size), cardSize.width - Radius.l - size)
                : min(max(around.midY - place.origin.y, Radius.l + size), cardSize.height - Radius.l - size)
            let frame: CGRect = switch place.side {
            case .below: CGRect(x: along - size, y: -size, width: size * 2, height: size + Stroke.hairline)
            case .above: CGRect(x: along - size, y: cardSize.height - Stroke.hairline, width: size * 2, height: size + Stroke.hairline)
            case .trailing: CGRect(x: -size, y: along - size, width: size + Stroke.hairline, height: size * 2)
            case .leading: CGRect(x: cardSize.width - Stroke.hairline, y: along - size, width: size + Stroke.hairline, height: size * 2)
            case .centered: .zero
            }
            TourArrow(side: place.side).fill(Palette.surfaceRaised.color)
                .frame(width: frame.width, height: frame.height)
                .offset(x: frame.minX, y: frame.minY)
                .accessibilityHidden(true)
        }
    }
}
