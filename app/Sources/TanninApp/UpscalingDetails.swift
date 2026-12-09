import SwiftUI
import TanninKit

struct UpscalingDetailsSheet: View {
    struct Section {
        var header: String?
        var rows: [(String, String)]
    }

    @Environment(\.dismiss) private var dismiss
    let title: String
    let sections: [Section]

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
            HStack {
                Spacer()
                Button(T("metalFX.details.done")) { dismiss() }.buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction)
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidth)
    }

    static func sections(_ d: MetalFXUpscaling.MacDetails) -> [Section] {
        [Section(rows: [
            (T("metalFX.details.date"), d.date.map(date) ?? T("metalFX.details.unknown")),
            (T("metalFX.details.gpu"), d.gpu.isEmpty ? T("metalFX.details.unknown") : d.gpu),
            (T("metalFX.details.screen"), T("metalFX.details.screen.value", size(d.width, d.height), String(d.refreshRate))),
            (T("metalFX.details.render"), size(d.width / 2, d.height / 2)),
            (T("metalFX.details.output"), size(d.width, d.height)),
            (T("metalFX.details.time"), ms(d.milliseconds)),
         ]),
         Section(header: T("metalFX.details.result"), rows: [
            (T("metalFX.details.limit.mac"), ms(d.limit)),
            (T("metalFX.details.decision"), T(d.on ? "metalFX.details.on" : "metalFX.details.off")),
            (T("metalFX.details.byHand"), T(d.changedByHand ? "metalFX.details.byHand.yes" : "metalFX.details.byHand.no")),
         ])]
    }

    static func sections(_ d: MetalFXUpscaling.GameDetails) -> [Section] {
        let unknown = T("metalFX.details.unknown")
        var first: [(String, String)] = [
            (T("metalFX.details.date"), d.date.map(date) ?? unknown),
            (T("metalFX.details.engine"), d.engine ?? unknown),
            (T("metalFX.details.gpu"), d.gpu ?? unknown),
            (T("metalFX.details.screen"), d.screen.map { T("metalFX.details.screen.value", $0.replacingOccurrences(of: "x", with: " × "), d.refreshRate.map(String.init) ?? "?") } ?? unknown),
            (T("metalFX.details.render"), d.input.replacingOccurrences(of: "x", with: " × ")),
        ]
        if let output = d.output { first.append((T("metalFX.details.output"), output.replacingOccurrences(of: "x", with: " × "))) }
        var sections = [Section(rows: first)]
        var with: [(String, String)] = []
        var without: [(String, String)] = []
        for (index, run) in d.runs.enumerated() {
            with.append((T("metalFX.details.run", String(index + 1)), T("metalFX.details.fps2", fps(run[0]), fps(run[3]))))
            without.append((T("metalFX.details.run", String(index + 1)), T("metalFX.details.fps2", fps(run[1]), fps(run[2]))))
        }
        if let average = d.with { with.append((T("metalFX.details.average"), T("metalFX.details.fps", fps(average)))) }
        if let average = d.without { without.append((T("metalFX.details.average"), T("metalFX.details.fps", fps(average)))) }
        if !with.isEmpty { sections.append(Section(header: T("metalFX.details.with"), rows: with)) }
        if !without.isEmpty { sections.append(Section(header: T("metalFX.details.without"), rows: without)) }
        var result: [(String, String)] = []
        if let average = d.without {
            result.append((T("metalFX.details.limit.game"), T("metalFX.details.fps", fps(average * MetalFXUpscaling.keepRatio))))
        }
        result.append((T("metalFX.details.decision"), d.turnedOn.map { T($0 ? "metalFX.details.on" : "metalFX.details.off") } ?? T("metalFX.details.notCompared")))
        result.append((T("metalFX.details.byHand"), T(d.setByHand == nil ? "metalFX.details.byHand.no" : "metalFX.details.byHand.yes")))
        sections.append(Section(header: T("metalFX.details.result"), rows: result))
        return sections
    }

    private static func date(_ date: Date) -> String { date.formatted(date: .abbreviated, time: .shortened) }
    private static func size(_ width: Int, _ height: Int) -> String { "\(width) × \(height)" }
    private static func fps(_ value: Double) -> String { String(format: "%.1f", value) }
    private static func ms(_ value: Double) -> String { T("metalFX.details.ms", String(format: "%.2f", value)) }
}
