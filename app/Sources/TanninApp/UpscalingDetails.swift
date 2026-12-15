import SwiftUI
import TanninKit

enum UpscalingText {
    static func size(_ size: PixelSize) -> String { T("metalFX.size", String(size.width), String(size.height)) }
    static func fps(_ value: Double) -> String { String(format: "%.1f", value) }
    static func ms(_ value: Double) -> String { String(format: "%.1f", value) }

    static func step(_ scale: RenderScale, on screen: GameScreen) -> String {
        if scale == screen.most { return T("metalFX.step.full", size(scale.size(of: screen.size))) }
        return T("metalFX.step", size(scale.size(of: screen.size)), Int((scale.value / screen.most.value * 100).rounded()))
    }

    static func use(_ setting: MetalFXUpscaling.Setting, on screen: GameScreen) -> String {
        setting.scale == screen.most ? T("game.metalFX.use.full", size(screen.ownSize))
            : T("game.metalFX.use.upscaled", size(setting.scale.size(of: screen.size)), size(screen.ownSize))
    }

    static func source(_ source: MetalFXUpscaling.Source, inSettings: Bool) -> String {
        T("metalFX.advanced.source.\(source.rawValue)" + (inSettings && source == .macByHand ? ".here" : ""))
    }

    static func manual(_ manual: ManualResolution, screen: GameScreen, upscales: Bool) -> [String] {
        func about(_ value: Double) -> String { String(format: "%.0f", value) }
        func upscaled(_ size: PixelSize) -> [String] {
            upscales && size.pixels < screen.ownSize.pixels ? [T("game.metalFX.manual.upscales", self.size(size), self.size(screen.ownSize))] : []
        }
        guard let choose = manual.choose else {
            if manual.gpuHasTime { return [T("game.metalFX.manual.keep") + " " + T("game.metalFX.manual.keep.processor")] + upscaled(manual.now) }
            let next = manual.higher.map { " " + T("game.metalFX.manual.keep.higher", size($0), about(manual.higherFPS)) } ?? ""
            return [T("game.metalFX.manual.keep") + next] + upscaled(manual.now)
        }
        return [T("game.metalFX.manual.choose", size(choose), about(manual.fps))] + upscaled(choose)
            + (manual.lower.map { [T("game.metalFX.manual.lower", size($0))] } ?? [])
            + (manual.higher.map { [T("game.metalFX.manual.higher", size($0))] } ?? [])
    }
}

struct UpscalingDetailsSheet: View {
    struct Section {
        var header: String?
        var rows: [(String, String)]
    }

    @Environment(\.dismiss) private var dismiss
    let title: String
    let sections: [Section]
    var files: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text(title).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            Form {
                ForEach(sections.indices, id: \.self) { index in
                    SwiftUI.Section {
                        ForEach(sections[index].rows.indices, id: \.self) { row in
                            LabeledContent(sections[index].rows[row].0) {
                                Text(sections[index].rows[row].1).multilineTextAlignment(.trailing).textSelection(.enabled)
                            }
                        }
                    } header: {
                        if let header = sections[index].header { Text(header) }
                    }
                }
            }
            .formStyle(.grouped)
            .frame(minHeight: Size.sheetListHeight)
            HStack {
                if let files {
                    Button(T("game.metalFX.data.files")) { NSWorkspace.shared.activateFileViewerSelecting([files]) }.buttonStyle(SecondaryButtonStyle())
                }
                Spacer()
                Button(T("metalFX.details.done")) { dismiss() }.buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction)
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidthLog)
    }

    private static func screenRow(_ screen: GameScreen) -> (String, String) {
        (T("metalFX.details.screen"), T("metalFX.details.screen.value", UpscalingText.size(screen.ownSize), String(screen.refreshRate)))
    }

    static func sections(_ c: MetalFXUpscaling.MacCalibration) -> [Section] {
        [Section(rows: [
            (T("metalFX.details.date"), date(c.date)), (T("metalFX.details.gpu"), c.gpu), screenRow(c.screen),
            (T("metalFX.details.macLimit"), T("metalFX.details.ms", UpscalingText.ms(c.limit))),
         ]),
         Section(header: T("metalFX.details.tried"), rows: c.steps.map { step in
            (UpscalingText.step(step.scale, on: c.screen),
             step.upscale > 0 ? T("metalFX.details.macStep", UpscalingText.ms(step.draw), UpscalingText.ms(step.upscale))
                : T("metalFX.details.macStep.full", UpscalingText.ms(step.draw)))
         }),
         Section(header: T("metalFX.details.chosen"), rows: [
            (T("metalFX.advanced.resolution"), UpscalingText.step(c.chosen, on: c.screen)),
            (T("metalFX.details.why"), c.games >= 2 ? T("metalFX.details.macWhy.games", c.games)
                : T((c.steps.first { $0.scale == c.chosen }?.total ?? 0) <= c.limit ? "metalFX.details.macWhy.scene" : "metalFX.details.macWhy.lowest")),
         ])]
    }

    static func sections(_ c: MetalFXUpscaling.GameCalibration) -> [Section] {
        let target = UpscalingRule.target(refreshRate: c.screen.refreshRate)
        var chosen: [(String, String)] = []
        switch c.outcome {
        case .chosen(let scale):
            chosen.append((T("metalFX.advanced.resolution"), UpscalingText.step(scale, on: c.screen)))
            let scene = c.ownScene.map { " " + T("game.metalFX.manual.scene", UpscalingText.size($0)) } ?? ""
            chosen.append((T("metalFX.details.why"), why(UpscalingRule.reason(for: scale, in: c.steps, steps: c.screen.steps, refreshRate: c.screen.refreshRate, known: c.known),
                                                         target: target) + scene))
        case .notPossible:
            chosen.append((T("metalFX.details.why"), T("metalFX.details.why.manual")))
        }
        chosen.append((T("metalFX.details.not"), T("metalFX.details.not.value")))
        return [
            Section(rows: [(T("metalFX.details.date"), date(c.date)), (T("metalFX.details.engine"), c.context.engine),
                           (T("metalFX.details.gpu"), c.context.gpu), screenRow(c.screen),
                           (T(c.limit < target ? "metalFX.details.target.lowered" : "metalFX.details.target"), T("metalFX.details.fps", UpscalingText.fps(c.limit)))]),
            Section(header: T("metalFX.details.tried"), rows: c.steps.enumerated().map { index, step in
                let kept = UpscalingRule.keptItsResolution(index, in: c.steps)
                return (kept ? T("metalFX.details.asked", UpscalingText.size(step.size)) : UpscalingText.size(step.size), stepText(step, kept: kept, verdict: c.verdict(index), limit: c.limit))
            }),
            Section(header: T("metalFX.details.chosen"), rows: chosen),
        ]
    }

    static func why(_ reason: UpscalingRule.Reason, target: Double) -> String {
        switch reason {
        case .full: T("metalFX.details.why.full")
        case .highest: T("metalFX.details.why.highest")
        case .estimated: T("metalFX.details.why.estimated")
        case .gameKeptItsResolution: T("metalFX.details.why.kept")
        case .gameSetsItsScene: T("metalFX.details.why.scene")
        case .lowestLimit: T("metalFX.details.why.lowest", UpscalingText.fps(target))
        case .nothingSmooth: T("metalFX.details.why.nothing")
        }
    }

    static func stepText(_ step: StepResult, kept: Bool, verdict: Double, limit: Double) -> String {
        if kept, let scene = step.scene { return T("game.metalFX.check.kept", UpscalingText.size(scene), UpscalingText.fps(step.fps)) }
        var text = T("metalFX.details.step", UpscalingText.fps(step.fps), UpscalingText.ms(step.gpu), UpscalingText.fps(step.low))
        if (verdict >= limit) != (step.fps >= limit) { text += "\n" + T("game.metalFX.check.close", UpscalingText.fps(verdict)) }
        if !step.steady { text += "\n" + T("metalFX.details.moving") }
        if let scene = step.ownScene { text += "\n" + T("game.metalFX.check.scene", UpscalingText.size(scene)) }
        return text
    }

    private static func date(_ date: Date) -> String { date.formatted(date: .abbreviated, time: .shortened) }
}

struct UpscalingAdvanced: View {
    struct Column {
        var before: MetalFXUpscaling.Setting?
        var after: RenderScale?
        var now: MetalFXUpscaling.Setting
        var automatic: MetalFXUpscaling.Setting
    }

    @State private var open = false
    let screen: GameScreen
    let column: Column
    var inSettings = false
    var upscales: Bool?
    var inGame: PixelSize?
    var scene: PixelSize?
    let set: (RenderScale) -> Void
    let useCalibrated: () -> Void
    let useDefault: () -> Void

    var body: some View {
        DisclosureGroup(isExpanded: $open) {
            VStack(alignment: .leading, spacing: Space.m) {
                setting(T("metalFX.advanced.upscaling"), before: column.before.map { onOff($0.scale) }, after: column.after.map(onOff)) {
                    Toggle(T("metalFX.advanced.upscaling"), isOn: Binding(get: { upscales ?? (column.now.scale < screen.most) }, set: { on in
                        if on, inGame != nil { return useCalibrated() }
                        set(on ? upscaled : screen.most)
                    }))
                    .toggleStyle(.switch).labelsHidden()
                }
                setting(T("metalFX.advanced.resolution"), before: column.before.map { UpscalingText.step($0.scale, on: screen) },
                        after: column.after.map { UpscalingText.step($0, on: screen) }) {
                    if let inGame {
                        Text(UpscalingText.size(inGame)).font(TypeStyle.body)
                    } else {
                        Picker(T("metalFX.advanced.resolution"), selection: Binding(get: { column.now.scale }, set: { set($0) })) {
                            ForEach(choices, id: \.self) { Text(UpscalingText.step($0, on: screen)).tag($0) }
                        }
                        .labelsHidden().fixedSize()
                    }
                }
                HStack(spacing: Space.m) {
                    if column.after != nil {
                        Button(T("metalFX.advanced.calibrated"), action: useCalibrated).buttonStyle(LinkButtonStyle())
                            .disabled(column.now.source == (inSettings ? .mac : .game))
                    }
                    Button(T("metalFX.advanced.default"), action: useDefault).buttonStyle(LinkButtonStyle())
                        .disabled(inSettings ? column.now.source == .tannin : column.now.source != .game && column.now.source != .gameByHand)
                }
                Text(T("metalFX.advanced.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, Space.s)
            .frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            Text(T("metalFX.advanced")).font(TypeStyle.callout).contentShape(Rectangle()).onTapGesture { open.toggle() }
        }
    }

    private var choices: [RenderScale] { Array(Set(screen.steps + [column.now.scale])).sorted() }

    private var upscaled: RenderScale {
        [column.after, column.automatic.scale, column.before?.scale, MetalFXUpscaling.tanninDefault(screen).scale].compactMap { $0 }
            .first { $0 < screen.most } ?? screen.steps[2]
    }

    static func inUse(upscaling: Bool, now: MetalFXUpscaling.Setting, upscales: Bool?, inGame: PixelSize?, screen: GameScreen) -> String {
        if upscaling { return T(upscales ?? (now.scale < screen.most) ? "metalFX.advanced.on" : "metalFX.advanced.off") }
        return inGame.map(UpscalingText.size) ?? UpscalingText.step(now.scale, on: screen)
    }

    private func onOff(_ scale: RenderScale) -> String { T(scale < screen.most ? "metalFX.advanced.on" : "metalFX.advanced.off") }

    private func setting(_ name: String, before: String?, after: String?, @ViewBuilder control: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text(name).font(TypeStyle.headline)
                Spacer(minLength: Space.m)
                control()
            }
            line(T("metalFX.advanced.before"), before ?? T("metalFX.advanced.none"), column.before.map { UpscalingText.source($0.source, inSettings: inSettings) })
            line(T("metalFX.advanced.after"), after ?? T("metalFX.advanced.none"),
                 name == T("metalFX.advanced.resolution") ? scene.map { T("game.metalFX.check.scene", UpscalingText.size($0)) } : nil)
            line(T("metalFX.advanced.now"), Self.inUse(upscaling: name == T("metalFX.advanced.upscaling"), now: column.now, upscales: upscales, inGame: inGame, screen: screen),
                 inGame == nil || column.now.source != .game ? UpscalingText.source(column.now.source, inSettings: inSettings) : T("metalFX.advanced.source.inGame"))
            if name == T("metalFX.advanced.resolution"), let scene, column.now.source == .game {
                Text(T("game.metalFX.check.scene", UpscalingText.size(scene))).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func line(_ label: String, _ value: String, _ source: String?) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(Palette.textSecondary.color)
            Spacer(minLength: Space.m)
            VStack(alignment: .trailing, spacing: 0) {
                Text(value)
                if let source { Text(source).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color) }
            }
            .multilineTextAlignment(.trailing)
        }
        .font(TypeStyle.callout)
        .accessibilityElement(children: .combine)
    }
}

struct MacUpscalingSection: View {
    @Environment(AppModel.self) private var model
    @State private var showingDetails = false

    var body: some View {
        let _ = model.upscalingRevision
        let defaults = AppDefaults.standard
        Section {
            if !model.upscalingSupported {
                LabeledContent(T("settings.graphics.metalFX")) { Text(T("settings.graphics.metalFX.unsupported")).foregroundStyle(Palette.textSecondary.color) }
            } else if let screen = model.macScreen() {
                let now = MetalFXUpscaling.macSetting(screen, defaults: defaults)
                let calibration = MetalFXUpscaling.macCalibration(screen, defaults: defaults)
                Toggle(isOn: Binding(get: { now.scale < screen.most }, set: { model.setUpscalingDefault(on: $0, screen: screen) })) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        HStack(spacing: Space.xs) {
                            Text(T("settings.graphics.metalFX"))
                            MetalFXHelpIcons()
                        }
                        Text(T("settings.graphics.metalFX.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                VStack(alignment: .leading, spacing: Space.s) {
                    if let step = model.macCalibrationStep {
                        Text(T("settings.graphics.metalFX.measuring", max(step, 1), screen.steps.count)).font(TypeStyle.callout)
                        ProgressView(value: Double(max(step, 1) - 1), total: Double(screen.steps.count)).progressViewStyle(.linear).tint(Palette.accentFill.color)
                    } else {
                        ForEach(Self.lines(now, calibration: calibration, screen: screen), id: \.self) { line in
                            Text(line).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    HStack(spacing: Space.m) {
                        Button(T(calibration == nil ? "settings.graphics.metalFX.measure" : "settings.graphics.metalFX.again")) { model.calibrateMac() }
                            .disabled(model.macCalibrationStep != nil)
                        if calibration != nil, model.macCalibrationStep == nil { Button(T("metalFX.details")) { showingDetails = true } }
                    }
                }
                .sheet(isPresented: $showingDetails) {
                    UpscalingDetailsSheet(title: T("metalFX.details.mac.title"), sections: calibration.map(UpscalingDetailsSheet.sections) ?? [])
                }
                UpscalingAdvanced(screen: screen,
                                  column: .init(before: calibration?.before, after: calibration?.chosen, now: now,
                                                automatic: MetalFXUpscaling.macSetting(screen, defaults: defaults, byHand: false)),
                                  inSettings: true,
                                  set: { model.setUpscalingDefault($0, screen: screen) },
                                  useCalibrated: { model.setUpscalingDefault(nil, screen: screen) },
                                  useDefault: { model.setUpscalingDefault(MetalFXUpscaling.tanninDefault(screen).scale, screen: screen, asDefault: true) })
            }
        }
    }

    static func lines(_ now: MetalFXUpscaling.Setting, calibration: MetalFXUpscaling.MacCalibration?, screen: GameScreen) -> [String] {
        let full = now.scale == screen.most
        let size = UpscalingText.size(now.scale.size(of: screen.size)), whole = UpscalingText.size(screen.ownSize)
        guard let calibration else {
            if now.source == .tannin { return [full ? T("settings.graphics.metalFX.default.full", whole) : T("settings.graphics.metalFX.default", size, whole)] }
            return [full ? T("settings.graphics.metalFX.result.full", whole) : T("settings.graphics.metalFX.result", size, whole), T("settings.graphics.metalFX.byHand")]
        }
        var lines = [full ? T("settings.graphics.metalFX.result.full", whole) : T("settings.graphics.metalFX.result", size, whole)]
        if now.source != .mac {
            lines.append(T("settings.graphics.metalFX.result.byHand", UpscalingText.step(calibration.chosen, on: screen)))
        } else if calibration.games >= 2 {
            lines.append(T("settings.graphics.metalFX.result.games", calibration.games))
        } else if let step = calibration.steps.first(where: { $0.scale == calibration.chosen }) {
            lines.append(T("settings.graphics.metalFX.result.scene", UpscalingText.ms(step.total), UpscalingText.ms(calibration.limit)))
        }
        return lines
    }
}
