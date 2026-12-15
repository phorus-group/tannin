import CoreGraphics
import Foundation
import ImageIO

public enum TanninIconFrame {
    public static let size = 1024
    public static let wineVariables = ["WINE_ICON_UNDERLAY", "WINE_ICON_OVERLAY", "WINE_ICON_INSET"]
    public static let inset = 0.183
    public static let settingKey = "iconFrame"

    public static func isOn(_ defaults: UserDefaults) -> Bool {
        defaults.object(forKey: settingKey) as? Bool ?? true
    }

    public static func apply(isOn: Bool, home: URL) {
        let env = isOn ? (try? wineEnvironment(writingTo: home.appending(path: "icon-frame"))) ?? [:] : [:]
        for variable in wineVariables {
            if let value = env[variable] { setenv(variable, value, 1) } else { unsetenv(variable) }
        }
    }

    public static func wineEnvironment(writingTo folder: URL) throws -> [String: String] {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var env = ["WINE_ICON_INSET": String(inset)]
        for (variable, name, layer) in [("WINE_ICON_UNDERLAY", "underlay.png", underlay()), ("WINE_ICON_OVERLAY", "overlay.png", overlay())] {
            guard let data = layer.flatMap(png) else { throw CocoaError(.fileWriteUnknown) }
            let file = folder.appending(path: name)
            try data.write(to: file, options: .atomic)
            env[variable] = file.path
        }
        return env
    }

    public static func image(icon: CGImage?, framed: Bool) -> CGImage? {
        let s = CGFloat(size)
        guard let ctx = context() else { return nil }
        let canvas = CGRect(x: 0, y: 0, width: s, height: s)
        guard framed else {
            guard let icon else { return nil }
            ctx.draw(icon, in: canvas)
            return ctx.makeImage()
        }
        guard let underlay = underlay(), let overlay = overlay() else { return nil }
        ctx.draw(underlay, in: canvas)
        if let icon { ctx.draw(icon, in: canvas.insetBy(dx: s * inset, dy: s * inset)) }
        ctx.draw(overlay, in: canvas)
        return ctx.makeImage()
    }

    private static var wine: [CGColor] { [color(0x9A3B49), color(0x4A1620)] }
    private static var outer: CGRect { CGRect(x: CGFloat(size) * 0.098, y: CGFloat(size) * 0.098, width: CGFloat(size) * 0.804, height: CGFloat(size) * 0.804) }
    private static var ring: CGPath { CGPath(roundedRect: outer, cornerWidth: CGFloat(size) * 0.18, cornerHeight: CGFloat(size) * 0.18, transform: nil) }
    private static var well: CGPath {
        let inner = outer.insetBy(dx: CGFloat(size) * 0.045, dy: CGFloat(size) * 0.045)
        return CGPath(roundedRect: inner, cornerWidth: CGFloat(size) * 0.14, cornerHeight: CGFloat(size) * 0.14, transform: nil)
    }

    private static func context() -> CGContext? {
        let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        ctx?.interpolationQuality = .high
        return ctx
    }

    static func underlay() -> CGImage? {
        guard let ctx = context() else { return nil }
        fill(ctx, ring, wine)
        ctx.addPath(well)
        ctx.setFillColor(color(0x1E1A1B))
        ctx.fillPath()
        return ctx.makeImage()
    }

    static func overlay() -> CGImage? {
        guard let ctx = context() else { return nil }
        let s = CGFloat(size)
        let band = CGMutablePath()
        band.addPath(ring)
        band.addPath(well)
        ctx.saveGState()
        ctx.addPath(band)
        ctx.clip(using: .evenOdd)
        fill(ctx, ring, wine)
        ctx.restoreGState()
        let badge = CGRect(x: outer.maxX - s * 0.235, y: outer.minY - s * 0.035, width: s * 0.27, height: s * 0.27)
        fill(ctx, CGPath(ellipseIn: badge, transform: nil), wine)
        let drop = CGRect(x: badge.midX - badge.width * 0.22, y: badge.midY - badge.height * 0.3,
                          width: badge.width * 0.44, height: badge.height * 0.58)
        fill(ctx, dropPath(drop), [color(0xF7E3D4), color(0xE9B9A3)])
        return ctx.makeImage()
    }

    public static func png(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, image, nil)
        return CGImageDestinationFinalize(dest) ? data as Data : nil
    }

    public static func load(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    public static func square(_ image: CGImage) -> CGImage? {
        let side = min(image.width, image.height)
        return image.cropping(to: CGRect(x: (image.width - side) / 2, y: (image.height - side) / 2, width: side, height: side))
    }

    private static func fill(_ ctx: CGContext, _ path: CGPath, _ colors: [CGColor]) {
        let box = path.boundingBox
        guard let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: [0, 1]) else { return }
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.drawLinearGradient(gradient, start: CGPoint(x: box.midX, y: box.maxY), end: CGPoint(x: box.midX, y: box.minY), options: [])
        ctx.restoreGState()
    }

    private static func dropPath(_ r: CGRect) -> CGPath {
        let path = CGMutablePath()
        let w = r.width, h = r.height, radius = w / 2
        let top = CGPoint(x: r.midX, y: r.maxY)
        let center = CGPoint(x: r.midX, y: r.minY + radius)
        path.move(to: top)
        path.addCurve(to: CGPoint(x: r.maxX, y: center.y),
                      control1: CGPoint(x: r.midX + w * 0.12, y: r.maxY - h * 0.22),
                      control2: CGPoint(x: r.maxX, y: center.y + h * 0.18))
        path.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi, clockwise: true)
        path.addCurve(to: top,
                      control1: CGPoint(x: r.minX, y: center.y + h * 0.18),
                      control2: CGPoint(x: r.midX - w * 0.12, y: r.maxY - h * 0.22))
        path.closeSubpath()
        return path
    }

    private static func color(_ hex: UInt32) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
