import Charts
import SwiftUI
import TanninKit

struct CalibrationProgressSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @AppStorage("calibrationMeasurementsOpen") private var measurementsOpen = false
    @State private var requested = false
    let game: LibraryGame

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text(T("game.metalFX.progress.title", game.name)).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            Text(T("game.metalFX.progress.intro")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let bottle = model.steamBottle?.url
                let status = bottle.flatMap { MetalFXUpscaling.status(appid: game.appid, bottle: $0, now: context.date) }
                let samples = bottle.map { MetalFXUpscaling.samples(appid: game.appid, bottle: $0) } ?? []
                let report = CalibrationReport.make(status: status, samples: samples)
                VStack(alignment: .leading, spacing: Space.m) {
                    CalibrationStatusView(appid: game.appid, requested: requested)
                    ScrollView {
                        VStack(alignment: .leading, spacing: Space.m) {
                            CalibrationChecklist(report: report, status: status)
                            DisclosureGroup(isExpanded: $measurementsOpen) {
                                CalibrationData(report: report, samples: samples).padding(.top, Space.s)
                            } label: {
                                Text(T("game.metalFX.data")).font(TypeStyle.headline)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: Size.windowMin.height / 2)
                    HStack(spacing: Space.s) {
                        HStack(spacing: Space.xs) {
                            Button(T("game.metalFX.progress.measureNow")) {
                                if let bottle { requested = MetalFXUpscaling.measureNow(appid: game.appid, bottle: bottle) }
                            }
                            .buttonStyle(SecondaryButtonStyle())
                            .disabled(model.runningGames[game.appid] == nil || status?.canMeasureNow != true)
                            InfoTip(text: T("game.metalFX.progress.measureNow.info"))
                        }
                        Spacer()
                        Button(T("metalFX.details.done")) { dismiss() }.buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction)
                    }
                }
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidthLog)
    }
}

struct CalibrationChecklist: View {
    let report: CalibrationReport
    let status: MetalFXUpscaling.CalibrationStatus?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            ForEach(report.blocks, id: \.number) { block in
                Text(T("game.metalFX.check.measurement", block.number)).font(TypeStyle.headline)
                    .foregroundStyle((block.state == .pending ? Palette.textSecondary : Palette.textPrimary).color)
                CalibrationRow(state: block.wait.state, title: T("game.metalFX.check.wait"), value: waitValue(block), info: T("game.metalFX.check.wait.info"))
                ForEach(block.steps, id: \.step) { step in
                    CalibrationRow(state: step.state,
                                   title: T("game.metalFX.check.step", step.step, T(step.metalFX ? "game.metalFX.check.with" : "game.metalFX.check.without")),
                                   value: stepValue(step))
                }
                CalibrationRow(state: block.record == nil ? .pending : .done, failed: block.record.map { $0.result != .kept } ?? false,
                               title: T("game.metalFX.check.result"), value: block.record.map(Self.result))
            }
            CalibrationRow(state: report.decisionState, title: T("game.metalFX.check.decision"), value: decisionValue)
        }
    }

    private func fps(_ value: Double) -> String { String(format: "%.1f", value) }

    private func waitValue(_ block: CalibrationReport.Block) -> String? {
        guard block.wait.state != .pending else { return nil }
        let wait = status?.wait ?? .init(value: block.wait.played, limit: 60)
        let steady = status?.steady ?? .init(value: block.wait.steady, limit: 20)
        let counts = block.number == 1
            ? T("game.metalFX.check.wait.first", block.wait.state == .done ? 60 : wait.value, 60, block.wait.state == .done ? 20 : steady.value, 20)
            : T("game.metalFX.check.wait.again", block.wait.state == .done ? 20 : steady.value, 20)
        guard block.wait.state == .running, let now = report.fps else { return counts }
        return counts + ", " + T("game.metalFX.check.now", String(format: "%.0f", now))
    }

    private func stepValue(_ step: CalibrationReport.Step) -> String? {
        switch step.state {
        case .pending: return nil
        case .done: return step.average.map { T("game.metalFX.check.step.done", fps($0)) }
        case .running:
            let now = String(format: "%.0f", report.fps ?? step.samples.last?.fps ?? 0)
            let second = status?.second ?? .init(value: step.samples.count, limit: 6)
            guard let average = step.average else { return T("game.metalFX.check.step.running", second.value, second.limit, now) }
            return T("game.metalFX.check.step.average", second.value, second.limit, now, fps(average))
        }
    }

    static func result(_ record: MetalFXUpscaling.Measurement) -> String {
        let percent = { (value: Double) in String(format: "%.0f", value * 100) }
        switch record.result {
        case .kept:
            return T(record.vote == true ? "game.metalFX.check.kept.on" : "game.metalFX.check.kept.off",
                     String(format: "%.1f", record.with), String(format: "%.1f", record.without))
        case .frameRate:
            let pair = record.withSteady ? (record.fps[1], record.fps[2], record.withoutApart) : (record.fps[0], record.fps[3], record.withApart)
            return T("game.metalFX.check.discarded.fps", String(format: "%.1f", pair.0), String(format: "%.1f", pair.1), percent(pair.2))
        case .scene:
            return T("game.metalFX.check.discarded.scene", String(format: "%.2f", record.passes.min() ?? 0),
                     String(format: "%.2f", record.passes.max() ?? 0), percent(record.passesApart))
        }
    }

    private var decisionValue: String? {
        switch report.decision {
        case .upscaled(let on, let with, let without):
            let ratio = status?.keepRatio ?? MetalFXUpscaling.keepRatio
            return T(on ? "game.metalFX.decision.on" : "game.metalFX.decision.off", fps(with), fps(without), fps(without * ratio),
                     String(format: "%.0f", ratio * 100), fps(without))
        case .full(let size): return T("game.metalFX.decision.full", size)
        case nil:
            if status?.phase == .stopped { return T("game.metalFX.status.stopped", status?.failed.limit ?? 6) }
            return T("game.metalFX.check.decision.pending")
        }
    }
}

struct CalibrationRow: View {
    let state: CalibrationReport.State
    var failed = false
    let title: String
    let value: String?
    var info: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            symbol.frame(width: Size.iconSmall)
            VStack(alignment: .leading, spacing: Space.xxs) {
                HStack(spacing: Space.xs) {
                    Text(title).font(TypeStyle.body)
                    if let info { InfoTip(text: info) }
                }
                if let value {
                    Text(value).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .foregroundStyle((state == .pending ? Palette.textSecondary : Palette.textPrimary).color)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var symbol: some View {
        switch state {
        case .done:
            Image(systemName: failed ? "xmark.circle.fill" : "checkmark.circle.fill")
                .foregroundStyle((failed ? Palette.statusFails : Palette.statusWorks).color).accessibilityHidden(true)
        case .running:
            ProgressView().controlSize(.small)
        case .pending:
            Image(systemName: "circle").foregroundStyle(Palette.textSecondary.color).accessibilityHidden(true)
        }
    }
}

struct CalibrationData: View {
    let report: CalibrationReport
    let samples: [MetalFXUpscaling.CalibrationSample]

    var body: some View {
        let chart = CalibrationChart(samples: samples)
        VStack(alignment: .leading, spacing: Space.m) {
            Text(T("game.metalFX.data.chart")).font(TypeStyle.headline)
            Chart {
                ForEach(Array(chart.spans.enumerated()), id: \.offset) { _, span in
                    RectangleMark(xStart: .value("start", span.start), xEnd: .value("end", span.end))
                        .foregroundStyle((span.metalFX ? Palette.accent : Palette.textSecondary).color.opacity(0.15))
                }
                ForEach(Array(chart.marks.enumerated()), id: \.offset) { _, mark in
                    RuleMark(x: .value("step", mark.second))
                        .foregroundStyle(Palette.textSecondary.color)
                        .annotation(position: .top, alignment: .leading) {
                            Text(String(mark.step)).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
                        }
                }
                ForEach(chart.points, id: \.second) { point in
                    LineMark(x: .value(T("game.metalFX.data.time"), point.second), y: .value(T("game.metalFX.data.fps"), point.fps))
                        .foregroundStyle(Palette.accent.color)
                }
            }
            .frame(height: Size.chartHeight)
            .accessibilityLabel(T("game.metalFX.data.chart"))
            let checks = report.blocks.compactMap(\.record)
            if !checks.isEmpty {
                Text(T("game.metalFX.data.checks")).font(TypeStyle.headline)
                ForEach(checks, id: \.number) { record in
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(T("game.metalFX.data.check.with", record.number, fps(record.fps[0]), fps(record.fps[3]), percent(record.withApart)))
                        Text(T("game.metalFX.data.check.without", record.number, fps(record.fps[1]), fps(record.fps[2]), percent(record.withoutApart)))
                        Text(T("game.metalFX.data.check.passes", record.number, String(format: "%.2f", record.passes.min() ?? 0),
                               String(format: "%.2f", record.passes.max() ?? 0), percent(record.passesApart)))
                        Text(CalibrationChecklist.result(record))
                    }
                    .font(TypeStyle.callout)
                    .textSelection(.enabled)
                }
            }
            Text(T("game.metalFX.data.samples")).font(TypeStyle.headline)
            Grid(alignment: .leading, horizontalSpacing: Space.m, verticalSpacing: Space.xxs) {
                GridRow {
                    ForEach(["time", "fps", "passes", "metalFX", "stage", "steady", "counted"], id: \.self) { key in
                        Text(T("game.metalFX.data.\(key)")).font(TypeStyle.caption).foregroundStyle(Palette.textSecondary.color)
                    }
                }
                ForEach(samples.reversed(), id: \.second) { sample in
                    GridRow {
                        Text(String(format: "%d:%02d", sample.second / 60, sample.second % 60))
                        Text(fps(sample.fps))
                        Text(String(format: "%.2f", sample.passes))
                        Text(T(sample.metalFX ? "game.metalFX.data.on" : "game.metalFX.data.off"))
                        Text(stage(sample))
                        Text(T(sample.step == 0 && sample.steady ? "game.metalFX.data.yes" : "game.metalFX.data.no"))
                        Text(T(sample.counted ? "game.metalFX.data.yes" : "game.metalFX.data.no"))
                    }
                    .font(TypeStyle.mono)
                }
            }
            .textSelection(.enabled)
        }
    }

    private func fps(_ value: Double) -> String { String(format: "%.1f", value) }
    private func percent(_ value: Double) -> String { String(format: "%.1f", value * 100) }

    private func stage(_ sample: MetalFXUpscaling.CalibrationSample) -> String {
        switch sample.step {
        case -1: T("game.metalFX.data.stage.paused")
        case -2: T("game.metalFX.data.stage.skipped")
        case 0: T("game.metalFX.data.stage.wait")
        default: T("game.metalFX.data.stage.step", sample.measurement, sample.step)
        }
    }
}
