import XCTest
@testable import HighballKit

final class TanninEngineManifestTests: XCTestCase {
    private var app: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func shippedManifests() throws -> [EngineManifest] {
        var files = [app.appending(path: "spike/engine-manifest.json")]
        let engines = app.appending(path: "spike/engines")
        if FileManager.default.fileExists(atPath: engines.path) {
            files += try FileManager.default.contentsOfDirectory(at: engines, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "json" }
        }
        return try files.map { try EngineManifest.load(from: $0) }
    }

    func testEveryShippedComponentComesFromATanninRelease() throws {
        for manifest in try shippedManifests() {
            for (name, component) in manifest.components {
                XCTAssertEqual(component.url.host, "github.com", "\(manifest.id) \(name): \(component.url)")
                XCTAssertTrue(component.url.path.hasPrefix("/tannin-app/tannin/releases/download/"),
                              "\(manifest.id) \(name): \(component.url)")
            }
        }
    }

    func testNoShippedManifestOffersD3DMetal() throws {
        for manifest in try shippedManifests() {
            XCTAssertNil(manifest.licenses, manifest.id)
            for (name, component) in manifest.components {
                let text = "\(name) \(component.url.absoluteString)".lowercased()
                for word in ["d3dmetal", "game-porting-toolkit", "gptk"] {
                    XCTAssertFalse(text.contains(word), "\(manifest.id) \(name): \(component.url)")
                }
            }
        }
    }

    func testTheAppShipsNoGamePortingToolkitLicence() throws {
        XCTAssertFalse(FileManager.default.fileExists(atPath: app.appending(path: "spike/d3dmetal-license.txt").path))
        let script = try String(contentsOf: app.appending(path: "Scripts/make-app.sh"), encoding: .utf8)
        XCTAssertFalse(script.contains("d3dmetal-license"))
        XCTAssertFalse(script.contains("B95M7DARU4"))
    }
}
