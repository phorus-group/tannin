import XCTest
@testable import TanninKit

final class GameKnownIssuesTests: XCTestCase {
    func testKnownIssuesOfAGameEntryAreRead() throws {
        let json = #"{"id":"testgame","title":"testname","status":"community","knownIssues":[{"symptom":"The picture stretches.","cause":"not diagnosed","fix":"None."}]}"#
        let entry = try JSONDecoder().decode(GameDBEntry.self, from: Data(json.utf8))
        XCTAssertEqual(entry.knownIssues?.map(\.symptom), ["The picture stretches."])
    }
}
