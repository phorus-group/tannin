import SwiftUI
import TanninKit

struct UpscalingDetailsSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let rows: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text(title).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            Form {
                ForEach(rows.indices, id: \.self) { index in
                    LabeledContent(rows[index].0) {
                        Text(rows[index].1).multilineTextAlignment(.trailing).textSelection(.enabled)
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

    static func rows(_ d: MetalFXUpscaling.MacDetails) -> [(String, String)] {
        [(T("metalFX.details.date"), d.date.map(date) ?? T("metalFX.details.unknown")),
         (T("metalFX.details.gpu"), d.gpu.isEmpty ? T("metalFX.details.unknown") : d.gpu),
         (T("metalFX.details.screen"), T("metalFX.details.screen.value", size(d.width, d.height), String(d.refreshRate))),
         (T("metalFX.details.render"), size(d.width / 2, d.height / 2)),
         (T("metalFX.details.output"), size(d.width, d.height)),
         (T("metalFX.details.time"), T("metalFX.details.ms", String(format: "%.2f", d.milliseconds))),
         (T("metalFX.details.limit.mac"), T("metalFX.details.ms", String(format: "%.2f", d.limit))),
         (T("metalFX.details.decision"), T(d.on ? "metalFX.details.on" : "metalFX.details.off")),
         (T("metalFX.details.byHand"), d.changedByHand ? T("metalFX.details.byHand.yes") : T("metalFX.details.byHand.no"))]
    }

    static func rows(_ d: MetalFXUpscaling.GameDetails) -> [(String, String)] {
        let unknown = T("metalFX.details.unknown")
        var rows: [(String, String)] = [
            (T("metalFX.details.date"), d.date.map(date) ?? unknown),
            (T("metalFX.details.engine"), d.engine ?? unknown),
            (T("metalFX.details.gpu"), d.gpu ?? unknown),
            (T("metalFX.details.screen"), d.screen.map { T("metalFX.details.screen.value", $0.replacingOccurrences(of: "x", with: " × "), d.refreshRate.map(String.init) ?? "?") } ?? unknown),
            (T("metalFX.details.render"), d.input.replacingOccurrences(of: "x", with: " × ")),
        ]
        if let output = d.output { rows.append((T("metalFX.details.output"), output.replacingOccurrences(of: "x", with: " × "))) }
        for (index, run) in d.runs.enumerated() {
            rows.append((T("metalFX.details.run.with", String(index + 1)), T("metalFX.details.fps2", fps(run[0]), fps(run[3]))))
            rows.append((T("metalFX.details.run.without", String(index + 1)), T("metalFX.details.fps2", fps(run[1]), fps(run[2]))))
        }
        if let with = d.with, let without = d.without {
            rows.append((T("metalFX.details.with"), T("metalFX.details.fps", fps(with))))
            rows.append((T("metalFX.details.without"), T("metalFX.details.fps", fps(without))))
        }
        rows.append((T("metalFX.details.limit.game"), T("metalFX.details.limit.game.value")))
        rows.append((T("metalFX.details.decision"), d.turnedOn.map { T($0 ? "metalFX.details.on" : "metalFX.details.off") } ?? T("metalFX.details.notCompared")))
        rows.append((T("metalFX.details.byHand"), d.setByHand.map { _ in T("metalFX.details.byHand.yes") } ?? T("metalFX.details.byHand.no")))
        return rows
    }

    private static func date(_ date: Date) -> String { date.formatted(date: .abbreviated, time: .shortened) }
    private static func size(_ width: Int, _ height: Int) -> String { "\(width) × \(height)" }
    private static func fps(_ value: Double) -> String { String(format: "%.1f", value) }
}
