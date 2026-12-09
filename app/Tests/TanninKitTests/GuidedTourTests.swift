import XCTest
@testable import TanninKit

final class GuidedTourTests: XCTestCase {
    func testTheTourVisitsEachPartInOrderAndEndsAfterTheLastStop() {
        var tour = GuidedTour(hasPlayableGame: true)
        var seen = [tour.current]
        while tour.next() { seen.append(tour.current) }
        XCTAssertEqual(seen, [.library, .addGame, .play, .steam, .bottles, .menuBar, .macApps])
        XCTAssertEqual(tour.current, .macApps)
        XCTAssertTrue(tour.isLast)
    }

    func testThePlayStopIsLeftOutWithoutAGameThatCanStart() {
        XCTAssertEqual(GuidedTour(hasPlayableGame: false).stops, [.library, .addGame, .steam, .bottles, .menuBar, .macApps])
    }

    func testBackGoesToThePreviousStopAndStaysOnTheFirst() {
        var tour = GuidedTour(hasPlayableGame: true)
        tour.back()
        XCTAssertEqual(tour.current, .library)
        XCTAssertTrue(tour.isFirst)
        XCTAssertTrue(tour.next())
        XCTAssertTrue(tour.next())
        tour.back()
        XCTAssertEqual(tour.current, .addGame)
    }

    func testTheTourStartsByItselfOnlyOnceAndNeverOverSetup() {
        XCTAssertTrue(GuidedTour.startsAutomatically(shown: false, setupOpen: false))
        XCTAssertFalse(GuidedTour.startsAutomatically(shown: true, setupOpen: false))
        XCTAssertFalse(GuidedTour.startsAutomatically(shown: false, setupOpen: true))
    }
}

final class TourPlacementTests: XCTestCase {
    private let card = CGSize(width: 300, height: 120)
    private let bounds = CGSize(width: 1100, height: 720)

    func testTheCardGoesUnderTheControlWhenThereIsRoomAndStaysInsideTheWindow() {
        let place = TourPlacement.place(card: card, around: CGRect(x: 1000, y: 10, width: 80, height: 30), in: bounds, gap: 12, margin: 16)
        XCTAssertEqual(place.side, .below)
        XCTAssertEqual(place.origin, CGPoint(x: 784, y: 52))
    }

    func testTheCardGoesAboveAControlNearTheBottom() {
        let place = TourPlacement.place(card: card, around: CGRect(x: 400, y: 640, width: 100, height: 40), in: bounds, gap: 12, margin: 16)
        XCTAssertEqual(place.side, .above)
        XCTAssertEqual(place.origin, CGPoint(x: 300, y: 508))
    }

    func testTheCardGoesBesideATallControl() {
        let place = TourPlacement.place(card: card, around: CGRect(x: 240, y: 60, width: 500, height: 640), in: bounds, gap: 12, margin: 16)
        XCTAssertEqual(place.side, .trailing)
        XCTAssertEqual(place.origin, CGPoint(x: 752, y: 320))
    }

    func testTheCardIsCentredWithoutAControlOrRoomAroundIt() {
        XCTAssertEqual(TourPlacement.place(card: card, around: nil, in: bounds, gap: 12, margin: 16),
                       TourPlacement(origin: CGPoint(x: 400, y: 300), side: .centered))
        let full = TourPlacement.place(card: card, around: CGRect(x: 0, y: 0, width: 1100, height: 720), in: bounds, gap: 12, margin: 16)
        XCTAssertEqual(full.side, .centered)
    }

    func testInstalledSteamHasNoTourStop() {
        XCTAssertEqual(GuidedTour(hasPlayableGame: true, steamInstalled: true).stops, [.library, .addGame, .play, .bottles, .menuBar, .macApps])
    }
}
