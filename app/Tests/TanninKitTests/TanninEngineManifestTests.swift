import XCTest
@testable import TanninKit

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
                XCTAssertTrue(component.url.path.hasPrefix("/phorus-group/tannin/releases/download/"),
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

    func testTheGraphicsLayersOfATanninEngineAreOffered() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "tannin-layers-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        for dir in ["engine/lib/wine/dxgi/dxmt/x86_64-windows", "engine/lib/dxvk/x86_64-windows"] {
            try FileManager.default.createDirectory(at: root.appending(path: dir), withIntermediateDirectories: true)
        }
        try EngineStore(paths: TanninPaths(home: root)).linkRuntime(root)
        let engine = InstalledEngine(manifest: EngineManifest(id: "testname", displayName: "testname", arch: "x86_64", minMacOS: "26.0", components: [:]), root: root)
        XCTAssertTrue(engine.ships("dxmt"))
        XCTAssertTrue(engine.ships("dxvk"))
        XCTAssertEqual(engine.rendererDir("dxmt")?.appending(path: "wine/x86_64-windows").resolvingSymlinksInPath().path,
                       root.appending(path: "engine/lib/wine/dxgi/dxmt/x86_64-windows").resolvingSymlinksInPath().path)
    }

    func testTheLibrariesOfATanninEngineAreFoundFirst() {
        let root = URL(fileURLWithPath: "/testname")
        let engine = InstalledEngine(manifest: EngineManifest(id: "testname", displayName: "testname", arch: "x86_64", minMacOS: "26.0", components: [:]), root: root)
        XCTAssertEqual(engine.baseEnvironment()["DYLD_FALLBACK_LIBRARY_PATH"]?.split(separator: ":").first.map(String.init), "/testname/engine/lib")
    }

    func testALocalEngineArchiveIsCheckedAgainstItsSHA256() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: "tannin-local-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let archive = dir.appending(path: "testname.tar.xz")
        try Data("testname".utf8).write(to: archive)
        let store = EngineStore(paths: TanninPaths(home: dir.appending(path: "home")))
        func component(_ sha: String) throws -> EngineManifest.Component {
            let json = #"{"kind": "engine", "url": "\#(archive.absoluteString)", "sha256": "\#(sha)"}"#
            return try JSONDecoder().decode(EngineManifest.Component.self, from: Data(json.utf8))
        }
        let right = try store.sha256(of: archive)
        let read = try await store.download(try component(right), name: "wine")
        XCTAssertEqual(read, archive)
        do {
            _ = try await store.download(try component(String(repeating: "0", count: 64)), name: "wine")
            XCTFail("a local archive with another SHA-256 was accepted")
        } catch TanninError.checksumMismatch {
        }
    }
}
