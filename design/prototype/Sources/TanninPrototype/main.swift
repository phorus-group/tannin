import AppKit
import SwiftUI

struct Gallery: View {
    @State private var nav = Nav()

    var body: some View {
        HStack(spacing: 0) {
            List(selection: Binding(get: { nav.current }, set: { if let v = $0 { nav.current = v } })) {
                ForEach(flows, id: \.self) { flow in
                    Section(flow) {
                        ForEach(shots.filter { $0.flow == flow }, id: \.id) { shot in
                            Text(shot.title).tag(shot.id)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .frame(width: 280)
            ScrollView([.horizontal, .vertical]) {
                if let shot = shotIndex[nav.current] {
                    shot.view()
                        .frame(width: shot.size.width, height: shot.size.height)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.l))
                        .shadow(color: .black.opacity(0.25), radius: 16, y: 6)
                        .padding(Space.xxl)
                        .environment(nav)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .underPageBackgroundColor))
        }
    }

    private var flows: [String] {
        var seen = Set<String>()
        return shots.map(\.flow).filter { seen.insert($0).inserted }
    }
}

@MainActor func render(_ shot: Shot, dark: Bool, to url: URL) {
    let nav = Nav()
    nav.current = shot.id
    let host = NSHostingView(rootView: shot.view().environment(nav).frame(width: shot.size.width, height: shot.size.height))
    let win = NSWindow(contentRect: NSRect(origin: CGPoint(x: -20000, y: -20000), size: shot.size), styleMask: [.borderless], backing: .buffered, defer: false)
    win.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    win.contentView = host
    host.wantsLayer = true
    win.orderFrontRegardless()
    host.layoutSubtreeIfNeeded()
    host.displayIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.25))
    let scale: CGFloat = 2
    let w = Int(shot.size.width * scale), h = Int(shot.size.height * scale)
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(h))
    ctx.scaleBy(x: scale, y: -scale)
    var bg = NSColor.black.cgColor
    NSAppearance(named: dark ? .darkAqua : .aqua)!.performAsCurrentDrawingAppearance { bg = Palette.surface.nsColor.cgColor }
    ctx.setFillColor(bg)
    ctx.fill(CGRect(origin: .zero, size: shot.size))
    host.layer!.render(in: ctx)
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
    win.orderOut(nil)
}

func hexString(_ v: UInt32) -> String { String(format: "#%06X", v) }

func luminance(_ v: UInt32) -> Double {
    func ch(_ c: UInt32) -> Double {
        let s = Double(c) / 255
        return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * ch((v >> 16) & 0xFF) + 0.7152 * ch((v >> 8) & 0xFF) + 0.0722 * ch(v & 0xFF)
}

func contrast(_ a: UInt32, _ b: UInt32) -> Double {
    let la = luminance(a), lb = luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
}

func blend(_ fg: UInt32, over bg: UInt32, alpha: Double) -> UInt32 {
    func ch(_ v: UInt32, _ shift: UInt32) -> Double { Double((v >> shift) & 0xFF) }
    var out: UInt32 = 0
    for shift in [UInt32(16), 8, 0] {
        let c = ch(fg, shift) * alpha + ch(bg, shift) * (1 - alpha)
        out |= UInt32(c.rounded()) << shift
    }
    return out
}

func writeDocs(to dir: URL) throws {
    var copy = "# Copy\n\nEvery label, message and button of Tannin, by screen. This file is written by the prototype\n(`swift run TanninPrototype --write-docs ..`) from `prototype/Sources/TanninPrototype/Copy.swift`,\nso the prototype shows the same text. `%@` is a value put in at run time, `%d` a number.\nThe app shows the typographic forms of the straight quotes and apostrophes in this file, as macOS does: \\u201C and \\u201D around a quoted value, and \\u2019 in words such as can't.\nButtons carry no ellipsis, the owner's decision of 2026-12-09, because in a toolbar it read as a title cut short. Menu items keep it, as macOS writes them.\n\n"
    var lastScreen = ""
    for entry in copyCatalog {
        if entry.screen != lastScreen {
            copy += "\n## \(entry.screen)\n\n"
            if let note = copyNotes[entry.screen], !copy.contains(note) { copy += note + "\n\n" }
            copy += "| Key | Text |\n|---|---|\n"
            lastScreen = entry.screen
        }
        copy += "| `\(entry.key)` | \(entry.text.replacingOccurrences(of: "|", with: "\\|")) |\n"
    }
    try copy.write(to: dir.appendingPathComponent("copy.md"), atomically: true, encoding: .utf8)

    var t = "| Token | Light | Dark | Use |\n|---|---|---|---|\n"
    for c in Palette.all { t += "| `\(c.name)` | `\(hexString(c.light))` | `\(hexString(c.dark))` | \(c.use) |\n" }
    t += "\n\nContrast of each text colour on each background it is used on, by the WCAG formula. The HIG\nspecifies 4.5:1 for text up to 17 pt and 3:1 from 18 pt. [Apple HIG on accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)\n\n| Text | Background | Light | Dark |\n|---|---|---|---|\n"
    for (fg, bg) in Palette.contrastPairs {
        let l = contrast(fg.light, bg.light), d = contrast(fg.dark, bg.dark)
        t += "| `\(fg.name)` | `\(bg.name)` | \(String(format: "%.1f", l)):1 | \(String(format: "%.1f", d)):1 |\n"
    }
    for status in [Palette.statusWorks, Palette.statusIssues, Palette.statusFails, Palette.statusUntested, Palette.statusInfo] {
        for bg in [Palette.surfaceRaised, Palette.surface] {
            let l = contrast(status.light, blend(status.light, over: bg.light, alpha: badgeFillOpacity))
            let d = contrast(status.dark, blend(status.dark, over: bg.dark, alpha: badgeFillOpacity))
            t += "| `\(status.name)` | badge fill on `\(bg.name)` | \(String(format: "%.1f", l)):1 | \(String(format: "%.1f", d)):1 |\n"
        }
    }
    t += "\n\n| Token | Value | Use |\n|---|---|---|\n"
    for (n, v, u) in Space.all { t += "| `Space.\(n)` | \(Int(v)) pt | \(u) |\n" }
    t += "\n\n| Token | Value | Use |\n|---|---|---|\n"
    for (n, v, u) in Radius.all { t += "| `Radius.\(n)` | \(n == "pill" ? "full" : "\(Int(v)) pt") | \(u) |\n" }
    for (n, v, u) in Stroke.all { t += "| `Stroke.\(n)` | \(Int(v)) pt | \(u) |\n" }
    t += "\n\n| Token | Value | Use |\n|---|---|---|\n"
    for (n, _, v, u) in TypeStyle.all { t += "| `TypeStyle.\(n)` | \(v) | \(u) |\n" }
    t += "\n\n| Token | Value | Use |\n|---|---|---|\n"
    for (n, v, u) in Size.all { t += "| `Size.\(n)` | \(v) pt | \(u) |\n" }
    t += "\n\n| Token | Duration | Use |\n|---|---|---|\n"
    for (n, v, u) in Motion.all { t += "| `Motion.\(n)` | \(Int(v * 1000)) ms, ease out | \(u) |\n" }
    try t.write(to: dir.appendingPathComponent("tokens-tables.md"), atomically: true, encoding: .utf8)

    var list = "| File | Flow | Screen and state |\n|---|---|---|\n"
    for shot in shots { list += "| `\(shot.id)-light.png`, `\(shot.id)-dark.png` | \(shot.flow) | \(shot.title) |\n" }
    try list.write(to: dir.appendingPathComponent("screenshots/index.md"), atomically: true, encoding: .utf8)
}

let args = CommandLine.arguments
let app = NSApplication.shared

if let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count {
    app.setActivationPolicy(.prohibited)
    let dir = URL(fileURLWithPath: args[i + 1])
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let only = args.firstIndex(of: "--only").map { args[$0 + 1] }
    MainActor.assumeIsolated {
        for shot in shots where only == nil || shot.id == only {
            render(shot, dark: false, to: dir.appendingPathComponent("\(shot.id)-light.png"))
            render(shot, dark: true, to: dir.appendingPathComponent("\(shot.id)-dark.png"))
        }
        let icon = Shot(id: "appicon-1024", flow: "", title: "", size: CGSize(width: 1024, height: 1024)) { AnyView(AppIcon(size: 1024)) }
        render(icon, dark: false, to: dir.appendingPathComponent("appicon-1024.png"))
    }
    print("Wrote \(shots.count * 2 + 1) images to \(dir.path)")
    exit(0)
}

if let i = args.firstIndex(of: "--write-docs"), i + 1 < args.count {
    do {
        try writeDocs(to: URL(fileURLWithPath: args[i + 1]))
        print("Wrote copy.md, tokens-tables.md and screenshots/index.md")
        exit(0)
    } catch {
        print("Could not write the documents: \(error)")
        exit(1)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow?
    func applicationDidFinishLaunching(_ notification: Notification) {
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1500, height: 900), styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        win.title = "Tannin prototype"
        win.contentView = NSHostingView(rootView: Gallery())
        win.center()
        win.makeKeyAndOrderFront(nil)
        window = win
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
