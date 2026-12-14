import Charts
import SwiftUI
import TanninKit

struct UpscalingSwitch: View {
    @Environment(AppModel.self) private var model
    @State private var confirming = false
    @State private var showingDetails = false
    @State private var showingProgress = false
    let game: MetalFXUpscaling.Game
    let name: String
    let ready: Bool

    var body: some View {
        let _ = model.upscalingRevision
        let defaults = AppDefaults.standard
        if let screen = model.gameScreen(game), let now = model.upscalingSetting(game) {
            let running = MetalFXUpscaling.running(game.id, defaults: defaults)
            let calibration = MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(spacing: Space.s) {
                    Text(T("game.metalFX")).font(TypeStyle.body).lineLimit(1).fixedSize()
                    MetalFXHelpIcons()
                    Spacer(minLength: Space.l)
                    Toggle(T("game.metalFX"), isOn: Binding(get: { calibration?.upscales(now) ?? (now.scale < screen.most) }, set: { model.setUpscaling(game, on: $0) }))
                        .toggleStyle(.switch).labelsHidden()
                }
                if running != nil {
                    Text(T("game.metalFX.calibrating")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    CalibrationStatusView(game: game)
                } else {
                    ForEach(lines(now, calibration: calibration, screen: screen) + (calibration?.open == true && model.isRunning(game) ? [T("game.metalFX.open")] : []), id: \.self) { line in
                        Text(line).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
                    }
                }
                HStack(spacing: Space.m) {
                    if running != nil {
                        Button(T("game.metalFX.progress")) { showingProgress = true }.buttonStyle(LinkButtonStyle())
                        Button(T("game.metalFX.calibrate.stop")) { model.stopCalibratingUpscaling(game) }.buttonStyle(LinkButtonStyle())
                    } else {
                        Button(T("game.metalFX.calibrate")) { confirming = true }
                            .buttonStyle(LinkButtonStyle())
                            .disabled(!ready || model.isRunning(game) || model.isStarting(game))
                        if calibration != nil {
                            Button(T("metalFX.details")) { showingDetails = true }.buttonStyle(LinkButtonStyle())
                        }
                    }
                }
                UpscalingAdvanced(screen: screen,
                                  column: .init(before: calibration?.before, after: calibration?.chosen, now: now,
                                                automatic: model.upscalingSetting(game, byHand: false) ?? now),
                                  upscales: calibration?.upscales(now), inGame: calibration?.gamesOwnSize, scene: calibration?.ownScene,
                                  set: { model.setUpscalingScale(game, $0, screen: screen) },
                                  useCalibrated: { model.setUpscalingScale(game, nil, screen: screen) },
                                  useDefault: { model.setUpscalingToDefault(game) })
            }
            .onAppear { model.collectUpscaling(game) }
            .sheet(isPresented: $showingDetails) {
                UpscalingDetailsSheet(title: T("metalFX.details.game.title", name), sections: calibration.map(UpscalingDetailsSheet.sections) ?? [],
                                      files: calibration?.steps.last?.samples.map { URL(fileURLWithPath: $0) })
            }
            .sheet(isPresented: $showingProgress) { CalibrationProgressSheet(game: game, name: name) }
            .alert(T("game.metalFX.calibrate.title", name), isPresented: $confirming) {
                Button(T("game.metalFX.calibrate.confirm")) { model.calibrateUpscaling(game) }
                Button(T("game.metalFX.calibrate.cancel"), role: .cancel) {}
            } message: {
                Text(T("game.metalFX.calibrate.body"))
            }
        }
    }

    private func lines(_ now: MetalFXUpscaling.Setting, calibration: MetalFXUpscaling.GameCalibration?, screen: GameScreen) -> [String] {
        Self.lines(now, calibration: calibration, screen: screen, context: model.upscalingContext(game),
                   others: !MetalFXUpscaling.calibrations(game.id, defaults: AppDefaults.standard).isEmpty)
    }

    static func lines(_ now: MetalFXUpscaling.Setting, calibration: MetalFXUpscaling.GameCalibration?, screen: GameScreen,
                      context: MetalFXUpscaling.Context, others: Bool) -> [String] {
        let manual = calibration?.decisive.map { ManualResolution(step: $0, screen: screen) }
        if let own = calibration?.gamesOwnSize {
            let why = [T("game.metalFX.manual.title"), T("game.metalFX.manual.why", UpscalingText.size(own))]
            guard now.source == .game else {
                return why + [T(now.source == .gameByHand ? "game.metalFX.manual.byHand" : "game.metalFX.manual.byDefault", UpscalingText.step(now.scale, on: screen))]
                    + changed(calibration, context: context)
            }
            return why + measured(calibration)
                + (manual.map { UpscalingText.manual($0, screen: screen, upscales: true) } ?? []) + changed(calibration, context: context)
        }
        if now.source == .game, let scene = calibration?.ownScene {
            return [UpscalingText.use(now, on: screen), T("game.metalFX.manual.scene", UpscalingText.size(scene))] + measured(calibration)
                + (now.scale == screen.most ? manual.map { UpscalingText.manual($0, screen: screen, upscales: false) } ?? [] : [])
                + heavier(calibration, now: now) + changed(calibration, context: context)
        }
        var lines = [UpscalingText.use(now, on: screen)]
        switch now.source {
        case .game:
            if let step = calibration?.step(now.scale) { lines.append(T("game.metalFX.from.game", UpscalingText.fps(step.fps))) }
        case .gameByHand:
            lines.append(T("game.metalFX.from.gameByHand"))
            if let chosen = calibration?.chosen { lines.append(T("game.metalFX.calibratedOther", UpscalingText.step(chosen, on: screen))) }
        default:
            if let chosen = calibration?.chosen {
                lines.append(T("game.metalFX.calibratedOther", UpscalingText.step(chosen, on: screen)))
            } else {
                lines.append(others ? T("game.metalFX.changed.screen") : T("game.metalFX.from.\(now.source.rawValue)"))
            }
        }
        return lines + heavier(calibration, now: now) + changed(calibration, context: context)
    }

    private static func changed(_ calibration: MetalFXUpscaling.GameCalibration?, context: MetalFXUpscaling.Context) -> [String] {
        guard let calibration else { return [] }
        if calibration.context.gpu != context.gpu { return [T("game.metalFX.changed.gpu")] }
        return calibration.context.engine != context.engine ? [T("game.metalFX.changed.engine")] : []
    }

    private static func heavier(_ calibration: MetalFXUpscaling.GameCalibration?, now: MetalFXUpscaling.Setting) -> [String] {
        guard now.source == .game, let calibration, let load = calibration.heavier else { return [] }
        return [T("game.metalFX.heavier", UpscalingText.fps(load.fps), UpscalingText.ms(load.gpu), UpscalingText.ms(calibration.step(now.scale)?.gpu ?? 0))]
    }

    private static func measured(_ calibration: MetalFXUpscaling.GameCalibration?) -> [String] {
        calibration?.decisive.map { [T("game.metalFX.manual.measured", UpscalingText.fps($0.fps))] } ?? []
    }
}

struct CalibrationStatusView: View {
    @Environment(AppModel.self) private var model
    let game: MetalFXUpscaling.Game
    static let firstFramesLimit: TimeInterval = 60

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let _ = model.upscalingRevision
            if let running = MetalFXUpscaling.running(game.id, defaults: AppDefaults.standard) {
                let live = model.isRunning(game)
                let status = live ? model.upscalingBottle(game).flatMap { MetalFXUpscaling.status(game, bottle: $0.url, now: context.date) } : nil
                let uncollected = model.upscalingBottle(game).map { MetalFXUpscaling.hasResult(game, bottle: $0.url) } ?? false
                let waits = (running.moved || !running.steps.isEmpty) && !uncollected && (!live || status?.phase == .done)
                VStack(alignment: .leading, spacing: Space.s) {
                    if waits {
                        Text(Self.nextText(running, running: live))
                            .font(TypeStyle.callout).fixedSize(horizontal: false, vertical: true)
                        if model.restartingForStep == game.id || model.isStarting(game) {
                            Text(T("game.metalFX.next.restarting", UpscalingText.size(running.next.size(of: running.screen.size)))).font(TypeStyle.callout)
                        } else {
                            Button(T(live ? "game.metalFX.next.restart" : "game.metalFX.next.start", UpscalingText.size(running.next.size(of: running.screen.size)))) {
                                model.continueCalibration(game)
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        }
                    } else {
                        if let status, status.phase != .done, !status.paused {
                            ProgressView(value: status.progress).progressViewStyle(.linear).tint(Palette.accentFill.color)
                        }
                        let last = live ? model.upscalingBottle(game).flatMap { MetalFXUpscaling.samples(game, bottle: $0.url).last } : nil
                        ForEach(Self.lines(running, status: status, running: live, since: model.runningSince(game), now: context.date,
                                           measured: model.gameMeasured(game), requested: requested, passes: last?.passes, scene: last?.scene), id: \.self) { line in
                            Text(line).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    static func nextText(_ calibration: MetalFXUpscaling.RunningCalibration, running: Bool) -> String {
        let next = UpscalingText.size(calibration.next.size(of: calibration.screen.size)), save = running ? " " + T("game.metalFX.next.save") : ""
        if calibration.moved { return T("game.metalFX.next.moved", next) + save }
        guard let last = calibration.steps.last else { return "" }
        let kept = UpscalingRule.keptItsResolution(calibration.steps.count - 1, in: calibration.steps)
        let text = kept && last.scene != nil
            ? T("game.metalFX.next.kept", UpscalingText.size(last.size), UpscalingText.size(last.scene!), UpscalingText.fps(last.fps), next)
            : T("game.metalFX.next", UpscalingText.fps(last.fps), UpscalingText.size(last.size), next)
        return text + save
    }

    private var requested: Bool { model.upscalingBottle(game).map { MetalFXUpscaling.measureRequested(game, bottle: $0.url) } ?? false }

    static func lines(_ calibration: MetalFXUpscaling.RunningCalibration, status: MetalFXUpscaling.Status?, running: Bool, since: Date?, now: Date,
                      measured: Bool?, requested: Bool = false, passes: Double? = nil, scene: PixelSize? = nil) -> [String] {
        guard running else { return [T("game.metalFX.progress.notRunning")] }
        guard let status else {
            let elapsed = max(now.timeIntervalSince(since ?? now), 0)
            if measured == false { return [T("game.metalFX.status.notMeasured")] }
            return [elapsed > firstFramesLimit ? T("game.metalFX.status.nothing", Int(elapsed)) : T("game.metalFX.status.waiting")]
        }
        if status.paused, status.phase != .done {
            let waiting = status.idle >= 60 ? T("game.metalFX.status.still", Int(status.idle / 60)) : T("game.metalFX.status.paused")
            return [waiting] + (requested && status.canMeasureNow ? [T("game.metalFX.progress.requested")] : [])
        }
        let asked = calibration.next.size(of: calibration.screen.size), fps = String(format: "%.0f", status.fps)
        let smaller = scene.flatMap { $0.width > 0 && Double($0.width) < Double(asked.width) * 0.9 ? $0 : nil }
        let size = smaller.map { T("game.metalFX.line.scene", UpscalingText.size(asked), UpscalingText.size($0)) } ?? UpscalingText.size(asked)
        var lines: [String] = []
        switch status.phase {
        case .start: lines.append(T("game.metalFX.line.start", size, status.wait.value, status.wait.limit, fps))
        case .steady: lines.append(T("game.metalFX.line.steady", size, status.steady.value, status.steady.limit, fps))
        case .measure:
            lines.append(T("game.metalFX.line.measure", size, status.window.value * status.second.limit + status.second.value,
                           status.window.limit * status.second.limit, fps))
        case .done: lines.append(T("game.metalFX.line.done", size))
        }
        if status.phase == .start || status.phase == .steady { lines.append(T("game.metalFX.line.play")) }
        if let passes, passes < 2, status.phase != .done { lines.append(T("game.metalFX.status.little")) }
        if requested, status.canMeasureNow { lines.append(T("game.metalFX.progress.requested")) }
        return lines
    }
}

struct CalibrationProgressSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @AppStorage("calibrationMeasurementsOpen", store: AppDefaults.standard) private var measurementsOpen = false
    let game: MetalFXUpscaling.Game
    let name: String

    var body: some View {
        let _ = model.upscalingRevision
        let defaults = AppDefaults.standard
        let running = MetalFXUpscaling.running(game.id, defaults: defaults)
        let screen = running?.screen ?? model.gameScreen(game)
        let done = screen.flatMap { MetalFXUpscaling.calibration(game.id, screen: $0, defaults: defaults) }
        VStack(alignment: .leading, spacing: Space.l) {
            Text(T("game.metalFX.progress.title", name)).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            if let screen {
                let steps = running?.steps ?? done?.steps ?? []
                let limit = running.map { UpscalingRule.limit($0.steps, steps: screen.steps, refreshRate: screen.refreshRate, known: $0.known) } ?? done?.limit ?? 0
                Text(T("game.metalFX.progress.intro", UpscalingText.fps(limit))).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.s) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                            CalibrationStepRow(step: step, limit: limit, verdict: UpscalingRule.verdict(step, known: running?.known ?? done?.known ?? []), kept: UpscalingRule.keptItsResolution(index, in: steps), screen: screen)
                        }
                        if let running {
                            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                                if model.isRunning(game) { ProgressView().controlSize(.small).frame(width: Size.iconSmall) }
                                else { Image(systemName: "circle").foregroundStyle(Palette.textSecondary.color).frame(width: Size.iconSmall).accessibilityHidden(true) }
                                VStack(alignment: .leading, spacing: Space.s) {
                                    Text(UpscalingText.step(running.next, on: screen)).font(TypeStyle.body)
                                    CalibrationStatusView(game: game)
                                }
                            }
                        } else if let done {
                            ForEach(UpscalingDetailsSheet.sections(done).last?.rows ?? [], id: \.0) { row in
                                LabeledContent(row.0) { Text(row.1).multilineTextAlignment(.trailing) }.font(TypeStyle.body)
                            }
                        }
                        if running != nil {
                            DisclosureGroup(isExpanded: $measurementsOpen) {
                                TimelineView(.periodic(from: .now, by: 1)) { _ in
                                    CalibrationData(samples: model.upscalingBottle(game).map { MetalFXUpscaling.samples(game, bottle: $0.url) } ?? []).padding(.top, Space.s)
                                }
                            } label: {
                                Text(T("game.metalFX.data")).font(TypeStyle.headline)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: Size.windowMin.height / 2)
            }
            HStack(spacing: Space.s) {
                if running != nil {
                    Button(T("game.metalFX.progress.measureNow")) {
                        if let bottle = model.upscalingBottle(game) { MetalFXUpscaling.measureNow(game, bottle: bottle.url) }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(!model.isRunning(game))
                    InfoTip(text: T("game.metalFX.progress.measureNow.info"))
                }
                Spacer()
                Button(T("metalFX.details.done")) { dismiss() }.buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction)
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidthLog)
    }
}

struct CalibrationStepRow: View {
    let step: StepResult
    let limit: Double
    let verdict: Double
    let kept: Bool
    let screen: GameScreen

    var body: some View {
        let smooth = verdict >= limit && !kept
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Image(systemName: smooth ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle((smooth ? Palette.statusWorks : Palette.statusFails).color).frame(width: Size.iconSmall).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(UpscalingText.step(step.scale, on: screen)).font(TypeStyle.body)
                ForEach(Self.texts(step, limit: limit, kept: kept, verdict: verdict, target: UpscalingRule.target(refreshRate: screen.refreshRate)), id: \.self) { line in
                    Text(line).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    static func texts(_ step: StepResult, limit: Double, kept: Bool, verdict: Double? = nil, target: Double? = nil) -> [String] {
        let counts = verdict ?? step.fps, lowered = limit < target ?? limit
        if kept, let scene = step.scene { return [T("game.metalFX.check.kept", UpscalingText.size(scene), UpscalingText.fps(step.fps))] }
        return [T("game.metalFX.check.done", UpscalingText.fps(step.fps), UpscalingText.ms(step.gpu), step.seconds)]
            + (step.ownScene.map { [T("game.metalFX.check.scene", UpscalingText.size($0))] } ?? [])
            + (counts != step.fps && (counts >= limit) != (step.fps >= limit) ? [T("game.metalFX.check.close", UpscalingText.fps(counts))] : [])
            + [T(lowered ? counts >= limit ? "game.metalFX.check.near" : "game.metalFX.check.far" : counts >= limit ? "game.metalFX.check.smooth" : "game.metalFX.check.slow")]
    }
}

struct CalibrationData: View {
    let samples: [MetalFXUpscaling.Sample]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(T("game.metalFX.data.chart")).font(TypeStyle.headline)
            Chart(samples, id: \.second) { sample in
                LineMark(x: .value(T("game.metalFX.data.time"), sample.second), y: .value(T("game.metalFX.data.fps"), sample.fps))
                    .foregroundStyle(Palette.accent.color)
            }
            .frame(height: Size.chartHeight)
            .accessibilityLabel(T("game.metalFX.data.chart"))
            Text(T("game.metalFX.data.samples")).font(TypeStyle.headline)
            Grid(alignment: .leading, horizontalSpacing: Space.m, verticalSpacing: Space.xxs) {
                GridRow {
                    ForEach(["time", "fps", "gpu", "passes", "size", "scene", "counted"], id: \.self) { key in
                        Text(T("game.metalFX.data.\(key)")).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                ForEach(samples.reversed(), id: \.second) { sample in
                    GridRow {
                        Text(String(format: "%d:%02d", sample.second / 60, sample.second % 60))
                        Text(String(format: "%.1f", sample.fps))
                        Text(String(format: "%.1f", sample.gpu))
                        Text(String(format: "%.0f", sample.passes))
                        Text(UpscalingText.size(sample.size))
                        Text(UpscalingText.size(sample.scene))
                        Text(T(sample.stage > 0 && sample.counted ? "game.metalFX.data.yes" : "game.metalFX.data.no"))
                    }
                    .font(TypeStyle.mono)
                }
            }
            .textSelection(.enabled)
        }
    }
}
