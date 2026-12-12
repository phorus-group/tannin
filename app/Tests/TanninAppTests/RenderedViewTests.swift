import AppKit
import SwiftUI
import XCTest

final class RenderedViewTests: XCTestCase {
    final class ThreadProbeView: NSView {
        nonisolated(unsafe) static var offMainReads = 0

        override func isAccessibilityElement() -> Bool { true }
        override func accessibilityRole() -> NSAccessibility.Role? { .group }
        override func accessibilityLabel() -> String? { "thread-probe" }
        override func accessibilityChildren() -> [Any]? {
            if !Thread.isMainThread { Self.offMainReads += 1 }
            return super.accessibilityChildren()
        }
    }

    struct ThreadProbe: NSViewRepresentable {
        func makeNSView(context: Context) -> ThreadProbeView { ThreadProbeView() }
        func updateNSView(_ view: ThreadProbeView, context: Context) {}
    }

    @MainActor
    func testTheAccessibilityTreeIsReadOnTheMainThreadWhereAppKitAndSwiftUIExpectIt() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the views needs the accessibility permission")
        ThreadProbeView.offMainReads = 0
        let rendered = RenderedView(VStack { Text("probe"); ThreadProbe().frame(width: 20, height: 20) }, width: 200, height: 200)
        defer { rendered.close() }
        try await rendered.settle()
        let elements = await rendered.elements()
        XCTAssertTrue(elements.contains { $0.label == "thread-probe" }, "\(elements.map { "\($0.role) \($0.label)" })")
        XCTAssertEqual(ThreadProbeView.offMainReads, 0)
    }
}
