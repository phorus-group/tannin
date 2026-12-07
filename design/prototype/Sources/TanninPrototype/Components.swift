import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    var large = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(large ? TypeStyle.headline : TypeStyle.body.weight(.medium))
            .foregroundStyle(Palette.onAccent.color)
            .padding(.horizontal, large ? Space.xl : Space.l)
            .frame(minHeight: large ? Size.buttonHeightLarge : Size.buttonHeight)
            .background(RoundedRectangle(cornerRadius: Radius.m).fill(Palette.accentFill.color))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var large = false
    var destructive = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(large ? TypeStyle.headline : TypeStyle.body)
            .foregroundStyle(destructive ? Palette.statusFails.color : Palette.textPrimary.color)
            .padding(.horizontal, large ? Space.xl : Space.l)
            .frame(minHeight: large ? Size.buttonHeightLarge : Size.buttonHeight)
            .background(RoundedRectangle(cornerRadius: Radius.m).fill(Palette.surfaceRaised.color))
            .overlay(RoundedRectangle(cornerRadius: Radius.m).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

struct LinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TypeStyle.body)
            .foregroundStyle(Palette.accent.color)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

let badgeFillOpacity = 0.14

struct StatusBadge: View {
    let compat: Compat
    var body: some View {
        HStack(spacing: Space.xs) {
            Image(systemName: compat.symbol).font(TypeStyle.callout.weight(.semibold))
            Text(compat.label).font(TypeStyle.callout.weight(.medium))
        }
        .foregroundStyle(compat.tint)
        .padding(.horizontal, Space.s)
        .padding(.vertical, Space.xxs)
        .background(Capsule().fill(compat.tint.opacity(badgeFillOpacity)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(T("ax.badge", compat.label))
    }
}

struct Card<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) { content }
            .padding(Space.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Radius.l).fill(Palette.surfaceRaised.color))
            .overlay(RoundedRectangle(cornerRadius: Radius.l).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
    }
}

enum BannerKind { case info, warning, error }

struct Banner<Actions: View>: View {
    let kind: BannerKind
    let title: String
    let message: String?
    let actions: Actions

    init(_ kind: BannerKind, title: String, message: String? = nil, @ViewBuilder actions: () -> Actions) {
        self.kind = kind; self.title = title; self.message = message; self.actions = actions()
    }

    private var tint: Color {
        switch kind {
        case .info: Palette.statusInfo.color
        case .warning: Palette.statusIssues.color
        case .error: Palette.statusFails.color
        }
    }

    private var symbol: String {
        switch kind {
        case .info: "info.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .error: "xmark.octagon.fill"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: Space.m) {
            Image(systemName: symbol).font(TypeStyle.bannerSymbol).foregroundStyle(tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(title).font(TypeStyle.headline).foregroundStyle(Palette.textPrimary.color)
                if let message, !message.isEmpty { Text(message).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true) }
                HStack(spacing: Space.s) { actions }.padding(.top, Space.xs)
            }
            Spacer(minLength: 0)
        }
        .padding(Space.l)
        .background(RoundedRectangle(cornerRadius: Radius.l).fill(tint.opacity(0.10)))
        .overlay(RoundedRectangle(cornerRadius: Radius.l).strokeBorder(tint.opacity(0.35), lineWidth: Stroke.hairline))
        .accessibilityElement(children: .contain)
    }
}

extension Banner where Actions == EmptyView {
    init(_ kind: BannerKind, title: String, message: String? = nil) {
        self.init(kind, title: title, message: message) { EmptyView() }
    }
}

struct ProgressBar: View {
    let value: Double
    var tint: Color = Palette.accentFill.color
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.separator.color)
                Capsule().fill(tint).frame(width: max(Size.progressHeight, geo.size.width * value))
            }
        }
        .frame(height: Size.progressHeight)
        .accessibilityElement()
        .accessibilityValue("\(Int(value * 100)) percent")
    }
}

enum StepState { case done, now, next, failed }

struct StepRow: View {
    let title: String
    let state: StepState
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: Space.m) {
            Group {
                switch state {
                case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.statusWorks.color)
                case .now: Image(systemName: "circle.dotted.circle").foregroundStyle(Palette.accent.color)
                case .next: Image(systemName: "circle").foregroundStyle(Palette.textSecondary.color)
                case .failed: Image(systemName: "xmark.circle.fill").foregroundStyle(Palette.statusFails.color)
                }
            }
            .font(TypeStyle.rowSymbol)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(title)
                    .font(state == .now ? TypeStyle.headline : TypeStyle.body)
                    .foregroundStyle(state == .next ? Palette.textSecondary.color : Palette.textPrimary.color)
                if let detail { Text(detail).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state == .done ? T("ax.stepDone", title) : state == .now ? T("ax.stepNow", title) : T("ax.stepNext", title))
    }
}

struct Cover: View {
    let game: Game
    var width: CGFloat = Size.coverWidth
    var height: CGFloat = Size.coverHeight
    var dimmed = false

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [Color(hue: game.hue, saturation: 0.45, brightness: 0.55), Color(hue: game.hue, saturation: 0.6, brightness: 0.18)], startPoint: .topLeading, endPoint: .bottomTrailing)
            if width >= Size.coverWidth / 2 {
                Text(game.name)
                    .font(.system(size: width / 8, weight: .heavy))
                .foregroundStyle(.white.opacity(0.92))
                    .padding(Space.m)
                    .lineLimit(3)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: Radius.l))
        .saturation(dimmed ? 0 : 1)
        .opacity(dimmed ? 0.55 : 1)
        .accessibilityHidden(true)
    }
}

struct EmptyState<Actions: View>: View {
    let symbol: String
    let title: String
    let message: String
    let actions: Actions

    init(symbol: String, title: String, message: String, @ViewBuilder actions: () -> Actions) {
        self.symbol = symbol; self.title = title; self.message = message; self.actions = actions()
    }

    var body: some View {
        VStack(spacing: Space.m) {
            Image(systemName: symbol).font(.system(size: Size.iconLarge, weight: .light)).foregroundStyle(Palette.textSecondary.color)
                .accessibilityHidden(true)
            Text(title).font(TypeStyle.title).foregroundStyle(Palette.textPrimary.color)
            Text(message).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color).multilineTextAlignment(.center).frame(maxWidth: 380)
            HStack(spacing: Space.s) { actions }.padding(.top, Space.s)
        }
        .padding(Space.xxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var mono = false
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color).frame(width: Size.labelColumn, alignment: .leading)
            Text(value).font(mono ? TypeStyle.mono : TypeStyle.body).foregroundStyle(Palette.textPrimary.color)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

struct SwitchRow: View {
    let label: String
    var hint: String? = nil
    let on: Bool
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(label).font(TypeStyle.body).foregroundStyle(Palette.textPrimary.color)
                if let hint { Text(hint).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer()
            SwitchMark(on: on)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(on ? "on" : "off")
        .accessibilityAddTraits(.isButton)
    }
}

struct SwitchMark: View {
    let on: Bool
    var body: some View {
        ZStack(alignment: on ? .trailing : .leading) {
            Capsule().fill(on ? Palette.accentFill.color : Palette.separator.color).frame(width: 32, height: 18)
            Circle().fill(.white).frame(width: 14, height: 14).padding(.horizontal, Space.xxs).shadow(radius: 0.5)
        }
    }
}

struct PopupMark: View {
    let value: String
    var body: some View {
        HStack(spacing: Space.s) {
            Text(value).font(TypeStyle.body).foregroundStyle(Palette.textPrimary.color)
            Image(systemName: "chevron.up.chevron.down").font(.system(size: 9, weight: .semibold)).foregroundStyle(Palette.textSecondary.color)
        }
        .padding(.horizontal, Space.s)
        .frame(height: Size.fieldHeight)
        .background(RoundedRectangle(cornerRadius: Radius.field).fill(Palette.surfaceRaised.color))
        .overlay(RoundedRectangle(cornerRadius: Radius.field).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
    }
}

struct FieldMark: View {
    let text: String
    var placeholder = false
    var symbol: String? = nil
    var body: some View {
        HStack(spacing: Space.s) {
            if let symbol { Image(systemName: symbol).foregroundStyle(Palette.textSecondary.color) }
            Text(text).font(TypeStyle.body).foregroundStyle(placeholder ? Palette.textSecondary.color : Palette.textPrimary.color)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s)
        .frame(height: Size.buttonHeight)
        .background(RoundedRectangle(cornerRadius: Radius.m).fill(Palette.surfaceRaised.color))
        .overlay(RoundedRectangle(cornerRadius: Radius.m).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
    }
}

struct SectionTitle: View {
    let text: String
    var body: some View {
        Text(text).font(TypeStyle.headline).foregroundStyle(Palette.textPrimary.color)
            .accessibilityAddTraits(.isHeader)
    }
}

struct AppIcon: View {
    var size: CGFloat = 128
    var body: some View {
        let r = size * 0.225
        ZStack {
            RoundedRectangle(cornerRadius: r, style: .continuous)
                .fill(LinearGradient(colors: [Color(nsColor: NSColor(hex: 0x9A3B49)), Color(nsColor: NSColor(hex: 0x4A1620))], startPoint: .top, endPoint: .bottom))
            DropShape()
                .fill(LinearGradient(colors: [Color(nsColor: NSColor(hex: 0xF7E3D4)), Color(nsColor: NSColor(hex: 0xE9B9A3))], startPoint: .top, endPoint: .bottom))
                .frame(width: size * 0.5, height: size * 0.64)
                .offset(y: -size * 0.02)
            PlayTriangle()
                .fill(Color(nsColor: NSColor(hex: 0x6E2433)))
                .frame(width: size * 0.17, height: size * 0.19)
                .offset(x: size * 0.033, y: size * 0.035)
        }
        .frame(width: size, height: size)
        .accessibilityLabel(T("ax.appIcon"))
    }
}

struct DropShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let top = CGPoint(x: rect.midX, y: rect.minY)
        let radius = w / 2
        let center = CGPoint(x: rect.midX, y: rect.maxY - radius)
        p.move(to: top)
        p.addCurve(to: CGPoint(x: rect.maxX, y: center.y), control1: CGPoint(x: rect.midX + w * 0.12, y: rect.minY + h * 0.22), control2: CGPoint(x: rect.maxX, y: center.y - h * 0.18))
        p.addArc(center: center, radius: radius, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        p.addCurve(to: top, control1: CGPoint(x: rect.minX, y: center.y - h * 0.18), control2: CGPoint(x: rect.midX - w * 0.12, y: rect.minY + h * 0.22))
        p.closeSubpath()
        return p
    }
}

struct PlayTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
