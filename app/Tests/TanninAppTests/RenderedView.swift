import AppKit
import ApplicationServices
import SwiftUI
@testable import TanninApp

@MainActor
final class RenderedView {
    struct Element: @unchecked Sendable {
        let role: String
        let label: String
        let value: String
        let help: String
        let element: AXUIElement

        @MainActor func press() -> Bool {
            AXUIElementPerformAction(element, kAXPressAction as CFString) == .success
        }
    }

    static var available: Bool { AXIsProcessTrusted() }

    private let window: NSWindow
    private let title = "rendered-\(UUID().uuidString)"

    init<V: View>(_ view: V, width: CGFloat, height: CGFloat) {
        NSApplication.shared.setActivationPolicy(.prohibited)
        NSApplication.shared.finishLaunching()
        window = NSWindow(contentRect: NSRect(x: -20_000, y: -20_000, width: width, height: height), styleMask: [.titled],
                          backing: .buffered, defer: false)
        window.title = title
        window.contentView = NSHostingView(rootView: view)
        window.orderFrontRegardless()
    }

    func elements() async -> [Element] {
        let pid = getpid(), title = title
        return await Task.detached {
            func string(_ element: AXUIElement, _ attribute: String) -> String {
                var value: CFTypeRef?
                AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
                return value.map { "\($0)" } ?? ""
            }
            func children(_ element: AXUIElement) -> [AXUIElement] {
                var value: CFTypeRef?
                AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &value)
                return (value as? [AXUIElement]) ?? []
            }
            var found: [Element] = []
            var pending = children(AXUIElementCreateApplication(pid)).filter { string($0, kAXTitleAttribute) == title }.reversed().map { $0 }
            while let element = pending.popLast() {
                let label = [string(element, kAXTitleAttribute), string(element, kAXDescriptionAttribute)].first { !$0.isEmpty } ?? ""
                found.append(Element(role: string(element, kAXRoleAttribute), label: label, value: string(element, kAXValueAttribute),
                                     help: string(element, kAXHelpAttribute), element: element))
                pending.append(contentsOf: children(element).reversed())
            }
            return found
        }.value
    }

    func texts() async -> String {
        await elements().flatMap { [$0.label, $0.value] }.filter { !$0.isEmpty }.joined(separator: "\n")
    }

    func popoverTexts() -> [String] {
        let pid = getpid()
        func value(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
            var value: CFTypeRef?
            AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
            return value
        }
        func string(_ element: AXUIElement, _ attribute: String) -> String { value(element, attribute).map { "\($0)" } ?? "" }
        var found: [String] = []
        var seen: [AXUIElement] = []
        func walk(_ element: AXUIElement, inPopover: Bool) {
            guard !seen.contains(where: { CFEqual($0, element) }) else { return }
            seen.append(element)
            let role = string(element, kAXRoleAttribute)
            let inside = inPopover || role == "AXPopover"
            if inside, role == kAXStaticTextRole { found.append(string(element, kAXValueAttribute)) }
            ((value(element, kAXChildrenAttribute) as? [AXUIElement]) ?? []).forEach { walk($0, inPopover: inside) }
        }
        let app = AXUIElementCreateApplication(pid)
        for window in (value(app, kAXWindowsAttribute) as? [AXUIElement]) ?? [] {
            walk(window, inPopover: false)
        }
        return found
    }

    func element(_ label: String) async -> Element? { await elements().first { $0.label == label } }

    func texts(waitingFor needle: String, seconds: Double = 5) async throws -> String {
        let deadline = ContinuousClock.now + .milliseconds(Int(seconds * 1000))
        var found = await texts()
        while !found.contains(needle), ContinuousClock.now < deadline {
            try await settle(0.1)
            found = await texts()
        }
        return found
    }

    func element(_ label: String, waiting seconds: Double) async throws -> Element? {
        let deadline = ContinuousClock.now + .milliseconds(Int(seconds * 1000))
        var found = await element(label)
        while found == nil, ContinuousClock.now < deadline {
            try await settle(0.1)
            found = await element(label)
        }
        return found
    }

    func settle(_ seconds: Double = 0.3) async throws {
        window.contentView?.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(Int(seconds * 1000)))
    }

    func close() { window.orderOut(nil) }
}
