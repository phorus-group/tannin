import Foundation

public enum TourStop: String, CaseIterable, Sendable {
    case library, addGame, play, steam, bottles, menuBar, macApps
}

public struct GuidedTour: Equatable, Sendable {
    public static let shownKey = "tourShown"

    public let stops: [TourStop]
    public private(set) var index = 0

    public init(hasPlayableGame: Bool, steamInstalled: Bool = false) {
        stops = TourStop.allCases.filter {
            (hasPlayableGame || $0 != .play) && (!steamInstalled || $0 != .steam)
        }
    }

    public var current: TourStop { stops[index] }
    public var isFirst: Bool { index == 0 }
    public var isLast: Bool { index == stops.count - 1 }

    public mutating func next() -> Bool {
        guard !isLast else { return false }
        index += 1
        return true
    }

    public mutating func back() {
        if !isFirst { index -= 1 }
    }

    public static func startsAutomatically(shown: Bool, setupOpen: Bool) -> Bool { !shown && !setupOpen }
}

public enum TourCardSide: Equatable, Sendable { case below, above, trailing, leading, centered }

public struct TourPlacement: Equatable, Sendable {
    public let origin: CGPoint
    public let side: TourCardSide

    public static func place(card: CGSize, around target: CGRect?, in bounds: CGSize, gap: CGFloat, margin: CGFloat) -> TourPlacement {
        let centred = TourPlacement(origin: CGPoint(x: (bounds.width - card.width) / 2, y: (bounds.height - card.height) / 2), side: .centered)
        guard let target else { return centred }
        func clamp(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat { min(max(value, low), max(low, high)) }
        let x = clamp(target.midX - card.width / 2, margin, bounds.width - margin - card.width)
        let y = clamp(target.midY - card.height / 2, margin, bounds.height - margin - card.height)
        if target.maxY + gap + card.height <= bounds.height - margin {
            return TourPlacement(origin: CGPoint(x: x, y: target.maxY + gap), side: .below)
        }
        if target.minY - gap - card.height >= margin {
            return TourPlacement(origin: CGPoint(x: x, y: target.minY - gap - card.height), side: .above)
        }
        if target.maxX + gap + card.width <= bounds.width - margin {
            return TourPlacement(origin: CGPoint(x: target.maxX + gap, y: y), side: .trailing)
        }
        if target.minX - gap - card.width >= margin {
            return TourPlacement(origin: CGPoint(x: target.minX - gap - card.width, y: y), side: .leading)
        }
        return centred
    }
}
