import Foundation

public struct PixelSize: Hashable, Codable, Sendable, CustomStringConvertible {
    public var width: Int
    public var height: Int
    public init(_ width: Int, _ height: Int) { self.width = width; self.height = height }
    public init?(_ text: String) {
        let parts = text.split(separator: "x").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        self.init(parts[0], parts[1])
    }
    public var pixels: Double { Double(width) * Double(height) }
    public var description: String { "\(width)x\(height)" }
}

public struct RenderScale: Hashable, Codable, Comparable, Sendable {
    public let part: Int
    public let whole: Int

    public init(_ part: Int, _ whole: Int) { self.part = part; self.whole = whole }

    public init?(_ text: String) {
        let parts = text.split(separator: "/").compactMap { Int($0) }
        guard parts.count == 2, parts[0] > 0, parts[1] >= parts[0] else { return nil }
        self.init(parts[0], parts[1])
    }

    public static let full = RenderScale(1, 1)
    public static let half = RenderScale(1, 2)
    public static let steps = [half, RenderScale(2, 3), RenderScale(3, 4), RenderScale(5, 6), full]

    public var value: Double { Double(part) / Double(whole) }
    public var percent: Int { Int((value * 100).rounded()) }
    public var text: String { "\(part)/\(whole)" }
    public var isFull: Bool { part == whole }

    public static func < (a: RenderScale, b: RenderScale) -> Bool { a.part * b.whole < b.part * a.whole }

    public func size(of screen: PixelSize) -> PixelSize {
        PixelSize(Int((Double(screen.width) * value).rounded()), Int((Double(screen.height) * value).rounded()))
    }

    public func over(_ other: RenderScale) -> RenderScale { times(RenderScale(other.whole, other.part)) }

    public func times(_ other: RenderScale) -> RenderScale {
        let part = part * other.part, whole = whole * other.whole
        func divisor(_ a: Int, _ b: Int) -> Int { b == 0 ? a : divisor(b, a % b) }
        let common = divisor(part, whole)
        return RenderScale(part / common, whole / common)
    }
}

public struct GameScreen: Hashable, Codable, Sendable {
    public var size: PixelSize
    public var refreshRate: Int
    public var most: RenderScale

    public init(size: PixelSize, refreshRate: Int, most: RenderScale = .full) {
        self.size = size; self.refreshRate = refreshRate; self.most = most
    }

    public var key: String { "\(size)@\(refreshRate)" + (most.isFull ? "" : "*\(most.text)") }
    public var steps: [RenderScale] { RenderScale.steps.map { $0.times(most) } }
    public var ownSize: PixelSize { most.size(of: size) }
}
