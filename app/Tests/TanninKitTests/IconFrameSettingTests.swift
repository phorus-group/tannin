import XCTest
@testable import TanninKit

final class IconFrameSettingTests: XCTestCase {
    private var home: URL!
    private var saved: [String: String] = [:]

    override func setUp() {
        home = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".build/tannin-icon-frame-\(UUID().uuidString)", directoryHint: .isDirectory)
        saved = ProcessInfo.processInfo.environment.filter { TanninIconFrame.wineVariables.contains($0.key) }
    }

    override func tearDown() {
        for variable in TanninIconFrame.wineVariables {
            if let value = saved[variable] { setenv(variable, value, 1) } else { unsetenv(variable) }
        }
        try? FileManager.default.removeItem(at: home)
    }

    func testTheFrameIsOnUntilTheSettingTurnsItOff() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "testname-\(UUID().uuidString)"))
        XCTAssertTrue(TanninIconFrame.isOn(defaults))
        defaults.set(false, forKey: TanninIconFrame.settingKey)
        XCTAssertFalse(TanninIconFrame.isOn(defaults))
    }

    func testProgramsStartedAfterwardsGetTheFrameOnlyWhileItIsOn() throws {
        TanninIconFrame.apply(isOn: true, home: home)
        let environment = ProcessInfo.processInfo.environment
        let underlay = try XCTUnwrap(environment["WINE_ICON_UNDERLAY"])
        let overlay = try XCTUnwrap(environment["WINE_ICON_OVERLAY"])
        XCTAssertEqual(environment["WINE_ICON_INSET"], String(TanninIconFrame.inset))
        XCTAssertTrue(FileManager.default.fileExists(atPath: underlay))
        XCTAssertTrue(FileManager.default.fileExists(atPath: overlay))
        XCTAssertTrue(underlay.hasPrefix(home.path))

        TanninIconFrame.apply(isOn: false, home: home)
        let after = ProcessInfo.processInfo.environment
        for variable in TanninIconFrame.wineVariables { XCTAssertNil(after[variable]) }
    }
}
