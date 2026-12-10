import XCTest
@testable import TanninKit

final class TestIsolationTests: XCTestCase {
    private let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    func testEveryTestProcessHasItsOwnHomeAndDefaults() throws {
        let environment = ProcessInfo.processInfo.environment
        let home = try XCTUnwrap(environment["TANNIN_HOME"])
        let defaults = try XCTUnwrap(environment["TANNIN_DEFAULTS"])
        let real = FileManager.default.homeDirectoryForCurrentUser.path
        XCTAssertFalse(home.hasPrefix(real + "/Library/Application Support"), home)
        XCTAssertFalse(home.hasPrefix(real + "/Applications"), home)
        XCTAssertEqual(TanninPaths().home.path, home)
        XCTAssertEqual(TanninPaths.defaultHome.path, home)
        XCTAssertEqual(MacApps.folder().path, home + "/Applications/Tannin")
        XCTAssertEqual(MacAppStub.folder().path, home + "/Applications/Tannin")
        XCTAssertEqual(GOGStore.macGamesDir.path, home + "/Applications/Tannin Games")
        XCTAssertFalse(AppDefaults.standard === UserDefaults.standard)
        AppDefaults.standard.set("testvalue", forKey: "testkey")
        XCTAssertEqual(UserDefaults(suiteName: defaults)?.string(forKey: "testkey"), "testvalue")
        XCTAssertNil(UserDefaults.standard.object(forKey: "testkey"))
        AppDefaults.standard.removeObject(forKey: "testkey")
    }

    func testNoSourceOrTestUsesTheSharedDefaultsOrTheRealHome() throws {
        let patterns = [
            "UserDefaults\\.standard(?!\\.(setVolatileDomain|volatileDomain))",
            "defaults: \\.standard\\b",
            "UserDefaults = \\.standard\\b",
            "@AppStorage\\((?![^)]*store:)[^)]*\\)",
            "homeDirectoryForCurrentUser\\.appending\\(path: \"(Applications/Tannin|Library/Application Support/Tannin)",
        ].map { try! NSRegularExpression(pattern: $0) }
        let allowed: Set<String> = ["Sources/TanninKit/UserHome.swift", "Tests/TanninKitTests/TestIsolationTests.swift"]
        var found: [String] = []
        for folder in ["Sources/TanninKit", "Sources/TanninApp", "Tests/TanninKitTests", "Tests/TanninAppTests"] {
            let files = FileManager.default.enumerator(at: app.appending(path: folder), includingPropertiesForKeys: nil)?
                .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" } ?? []
            for file in files {
                let relative = String(file.path.dropFirst(app.path.count + 1))
                guard !allowed.contains(relative) else { continue }
                let text = try String(contentsOf: file, encoding: .utf8)
                for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                    let line = String(line)
                    if patterns.contains(where: { $0.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil }) {
                        found.append("\(relative):\(number + 1): \(line.trimmingCharacters(in: .whitespaces))")
                    }
                }
            }
        }
        XCTAssertEqual(found, [], "use AppDefaults.standard and UserHome.url, which tests point at their own home")
    }
}
