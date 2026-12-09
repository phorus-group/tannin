import CoreGraphics
import Foundation
import ImageIO

public enum TanninIconFrame {
    public static let size = 1024

    public static func image(icon: CGImage?, framed: Bool) -> CGImage? {
        let s = CGFloat(size)
        guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        guard framed else {
            guard let icon else { return nil }
            ctx.draw(icon, in: CGRect(x: 0, y: 0, width: s, height: s))
            return ctx.makeImage()
        }
        let wine = [color(0x9A3B49), color(0x4A1620)]
        let outer = CGRect(x: s * 0.098, y: s * 0.098, width: s * 0.804, height: s * 0.804)
        fill(ctx, CGPath(roundedRect: outer, cornerWidth: s * 0.18, cornerHeight: s * 0.18, transform: nil), wine)

        let inner = outer.insetBy(dx: s * 0.045, dy: s * 0.045)
        let well = CGPath(roundedRect: inner, cornerWidth: s * 0.14, cornerHeight: s * 0.14, transform: nil)
        ctx.addPath(well)
        ctx.setFillColor(color(0x1E1A1B))
        ctx.fillPath()
        if let icon {
            ctx.saveGState()
            ctx.addPath(well)
            ctx.clip()
            ctx.draw(icon, in: inner.insetBy(dx: s * 0.04, dy: s * 0.04))
            ctx.restoreGState()
        }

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
