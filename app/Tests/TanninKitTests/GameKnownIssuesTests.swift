import XCTest
@testable import TanninKit

final class GameKnownIssuesTests: XCTestCase {
    func testKnownIssuesOfAGameEntryAreRead() throws {
        let json = #"{"id":"testgame","title":"testname","status":"community","knownIssues":[{"symptom":"The picture stretches.","cause":"not diagnosed","fix":"None."}]}"#
        let entry = try JSONDecoder().decode(GameDBEntry.self, from: Data(json.utf8))
        XCTAssertEqual(entry.knownIssues?.map(\.symptom), ["The picture stretches."])
    }
}

final class KnownIssueShownTextTests: XCTestCase {
    private func shown(_ symptom: String) -> String { GameDBEntry.KnownIssue(symptom: symptom).shown }

    func testTrackerReferencesAreNotShown() {
        XCTAssertEqual(shown("The Mac runs hot at first (M6, Wine 11 r35, highball-db#1583)."), "The Mac runs hot at first (M6, Wine 11 r35).")
        XCTAssertEqual(shown("All scenery draws tilted (highball-db#386)."), "All scenery draws tilted.")
        XCTAssertEqual(shown("Steam's own window stays black on the Wine 11 engine (highball#282)"), "Steam's own window stays black on the Wine 11 engine")
        XCTAssertEqual(shown("It still lags while driving (highball#788, 2026-11-25)."), "It still lags while driving.")
        XCTAssertEqual(shown("Audio crackles (reported in the main hub on an M5 MacBook Air, highball#187, and in matches on an M5 Pro, highball-db#243)."),
                       "Audio crackles (reported in the main hub on an M5 MacBook Air, and in matches on an M5 Pro).")
        XCTAssertEqual(shown("Client dies inside libcef (reported highball#119 on x64-crossover26.3-r8, DXMT)"), "Client dies inside libcef (DXMT)")
    }

    func testTextWithoutATrackerReferenceIsShownAsItIs() {
        XCTAssertEqual(shown("Sign in fails with a code (#1.000.7 signing in, #1.500.7 creating an account)"),
                       "Sign in fails with a code (#1.000.7 signing in, #1.500.7 creating an account)")
    }

    func testNoShippedSymptomShowsATrackerReference() throws {
        let games = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../compat-data/games").standardizedFileURL
        var count = 0
        for file in try FileManager.default.contentsOfDirectory(at: games, includingPropertiesForKeys: nil) where file.pathExtension == "json" {
            guard let entry = try? JSONDecoder().decode(GameDBEntry.self, from: Data(contentsOf: file)) else { continue }
            for issue in entry.knownIssues ?? [] {
                count += 1
                XCTAssertNil(issue.shown.range(of: #"highball(-db)?#\d"#, options: .regularExpression), "\(file.lastPathComponent): \(issue.shown)")
            }
        }
        XCTAssertGreaterThan(count, 0)
    }
}
