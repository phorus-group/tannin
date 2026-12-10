import SwiftUI
import XCTest
@testable import TanninApp

final class HelpTipTests: XCTestCase {
    @MainActor
    private func assertOpensOnPress<V: View>(_ view: V, label: String, text: String, file: StaticString = #filePath, line: UInt = #line) async throws {
        let rendered = RenderedView(view, width: 700, height: 500)
        defer { rendered.close() }
        try await rendered.settle()
        let icon = await rendered.element(label)
        XCTAssertNotNil(icon, "no element labelled \(label)", file: file, line: line)
        XCTAssertEqual(icon?.role, "AXButton", "\(label) can't be clicked", file: file, line: line)
        XCTAssertEqual(icon?.press(), true, "\(label) has no press action", file: file, line: line)
        try await rendered.settle()
        let shown = rendered.popoverTexts()
        XCTAssertTrue(shown.contains(text), "pressing \(label) shows \(shown), not \(text)", file: file, line: line)
    }

    @MainActor
    func testEveryHelpIconOpensItsTextWhenClicked() async throws {
        try XCTSkipUnless(RenderedView.available, "reading the views needs the accessibility permission")
        try await assertOpensOnPress(InfoTip(text: T("metalFX.info")), label: T("metalFX.info"), text: T("metalFX.info"))
        try await assertOpensOnPress(MetalFXHelpIcons(), label: T("metalFX.warning"), text: T("metalFX.warning"))
        try await assertOpensOnPress(StatusBadge(compat: .issues), label: T("ax.badge", Compat.issues.label, Compat.issues.help), text: Compat.issues.help)
        try await assertOpensOnPress(Banner(.warning, title: "testname"), label: T("banner.warning"), text: T("banner.warning"))
    }
}
