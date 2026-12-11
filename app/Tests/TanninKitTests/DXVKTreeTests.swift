import XCTest
@testable import TanninKit

final class DXVKTreeTests: XCTestCase {
    private func engine(arch: String, tree: Bool) throws -> InstalledEngine {
        let root = FileManager.default.temporaryDirectory.appending(path: "tannin-dxvk-\(UUID().uuidString)")
        let manifest = EngineManifest(id: arch == "arm64" ? "arm64-r40" : "x64-r40", displayName: "", arch: arch, minMacOS: "14.0", components: [:])
        let engine = InstalledEngine(manifest: manifest, root: root)
        try FileManager.default.createDirectory(at: engine.engineDir.appending(path: "lib/dxvk/\(manifest.pe64LibDir)"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: engine.renderersDir.appending(path: "dxvk"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: engine.renderersDir.appending(path: "dxvk/wine").path,
                                                   withDestinationPath: engine.engineDir.appending(path: "lib/dxvk").path)
        if tree {
            try FileManager.default.createDirectory(at: engine.engineDir.appending(path: "lib/wine/dxgi/dxvk/\(manifest.pe64LibDir)"),
                                                    withIntermediateDirectories: true)
        }
        return engine
    }

    func testTheDXVKModeOfAnEngineWithTheTreeAsksCompatdbForDXVK() throws {
        for arch in ["x86_64", "arm64"] {
            let engine = try engine(arch: arch, tree: true)
            defer { try? FileManager.default.removeItem(at: engine.root) }
            XCTAssertEqual(Renderer.dxvk.availability(in: engine), .available)
            let env = try Renderer.dxvk.environment(engine: engine)
            XCTAssertEqual(env["WINE_COMPATDB"], Renderer.dxvkCompatdbRules)
            XCTAssertNil(env["WINEDLLPATH_PREPEND"])
        }
        XCTAssertEqual(Renderer.dxvkCompatdbRules, "exe=*;dxgi=dxvk;d3d9=dxvk\nexe=steamwebhelper.exe;dxgi=dxmt;d3d9=default")
    }

    func testTheCompatdbRulesOfTheModeComeBeforeTheRulesOfTheLaunch() throws {
        let engine = try engine(arch: "arm64", tree: true)
        defer { try? FileManager.default.removeItem(at: engine.root) }
        let bottle = Bottle(url: engine.root.appending(path: "bottle"), settings: BottleSettings(name: "b", engineID: engine.id))
        let env = try bottle.environment(engine: engine, renderer: .dxvk, extra: ["WINE_COMPATDB": "exe=steam:620;dpi_aware=false"])
        XCTAssertEqual(env["WINE_COMPATDB"], Renderer.dxvkCompatdbRules + "\nexe=steam:620;dpi_aware=false")
        let dxmt = try bottle.environment(engine: engine, renderer: .wined3d, extra: ["WINE_COMPATDB": "exe=steam:620;dpi_aware=false"])
        XCTAssertEqual(dxmt["WINE_COMPATDB"], "exe=steam:620;dpi_aware=false")
    }
}
