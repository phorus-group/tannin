import Foundation
import TanninKit

struct CalibrationReport {
    enum State: Equatable { case done, running, pending }
    typealias Sample = MetalFXUpscaling.CalibrationSample

    struct Wait {
        var samples: [Sample]
        var played: Int
        var steady: Int
        var state: State
    }

    struct Step {
        var measurement: Int
        var step: Int
        var metalFX: Bool
        var samples: [Sample]
        var average: Double?
        var state: State
    }

    struct Block {
        var number: Int
        var wait: Wait
        var steps: [Step]
        var record: MetalFXUpscaling.Measurement?
        var state: State
    }

    var blocks: [Block] = []
    var decision: MetalFXUpscaling.Decision?
    var decisionState: State = .pending
    var fps: Double?
    var progress: Double = 0

    static func make(status: MetalFXUpscaling.CalibrationStatus?, samples: [Sample]) -> CalibrationReport {
        var report = CalibrationReport()
        let records = status?.measurements ?? []
        let phase = status?.phase
        let ended = phase == .done || phase == .stopped
        let current = records.count + 1
        let shown = ended ? records.count : max(current, 2)
        report.fps = status?.fps
        report.decision = status?.decision
        report.decisionState = ended ? .done : .pending
        for number in Array(1...max(shown, 1)) where number <= shown {
            let record = records.first { $0.number == number }
            let state: State = record != nil ? .done : number == current && !ended ? .running : .pending
            let measuring = state == .running && phase == .measure
            let waitState: State = state == .done || measuring ? .done : state
            let waited = samples.filter { $0.measurement == number && $0.step == 0 }
            let lastSteady = waited.reversed().prefix { $0.counted }.count
            let wait = Wait(samples: waited,
                            played: number == 1 ? (waitState == .done ? (waited.isEmpty ? 60 : min(waited.count, 60)) : status?.wait.value ?? 0) : 0,
                            steady: waitState == .done ? (waited.isEmpty ? 20 : min(lastSteady, 20)) : state == .running ? status?.steady.value ?? 0 : 0,
                            state: waitState)
            let steps = (1...4).map { step -> Step in
                let own = samples.filter { $0.measurement == number && $0.step == step }
                let counted = own.filter(\.counted).map(\.fps)
                let measured = counted.isEmpty ? nil : counted.reduce(0, +) / Double(counted.count)
                let stepState: State
                if state == .done { stepState = .done }
                else if measuring, let window = status?.window.value { stepState = step < window ? .done : step == window ? .running : .pending }
                else { stepState = .pending }
                return Step(measurement: number, step: step, metalFX: step == 1 || step == 4, samples: own,
                            average: record.map { $0.fps[step - 1] } ?? (stepState == .pending ? nil : measured), state: stepState)
            }
            report.blocks.append(Block(number: number, wait: wait, steps: steps, record: record, state: state))
        }
        let units = report.blocks.count * 5 + 1
        let done = report.blocks.reduce(0) { $0 + ($1.wait.state == .done ? 1 : 0) + $1.steps.filter { $0.state == .done }.count }
            + (report.decisionState == .done ? 1 : 0)
        report.progress = ended ? 1 : Double(done) / Double(units)
        return report
    }
}

struct CalibrationChart {
    struct Point: Equatable { var second: Int; var fps: Double }
    struct Span: Equatable { var start: Int; var end: Int; var measurement: Int; var step: Int; var metalFX: Bool }
    struct Mark: Equatable { var second: Int; var step: Int }
    var points: [Point] = []
    var spans: [Span] = []
    var marks: [Mark] { spans.map { Mark(second: $0.start, step: $0.step) } }

    init(samples: [MetalFXUpscaling.CalibrationSample]) {
        points = samples.map { Point(second: $0.second, fps: $0.fps) }
        for sample in samples where sample.step > 0 {
            if let last = spans.last, last.measurement == sample.measurement, last.step == sample.step {
                spans[spans.count - 1].end = sample.second
            } else {
                spans.append(Span(start: sample.second - 1, end: sample.second, measurement: sample.measurement, step: sample.step,
                                  metalFX: sample.metalFX))
            }
        }
    }
}
