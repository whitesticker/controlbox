import CoreGraphics
import XCTest
@testable import ControlBoxCore

final class DockSwipeTests: XCTestCase {
    func testMacOS27HorizontalPreFlipsWhenSystemNaturalScrollIsOn() {
        let pair = DockSwipe.makePair(
            offset: 0.75,
            axis: .horizontal,
            phase: .changed,
            exitSpeed: 0,
            useIOHIDPayload: true,
            naturalScrollDirection: true
        )
        XCTAssertNil(pair.companion)
        guard let event = pair.event else {
            XCTFail("Expected dock-swipe CGEvent")
            return
        }

        XCTAssertEqual(event.type.rawValue, 30)
        let attached = DockSwipe.PrivateHID.inspectAttached(on: event)
        XCTAssertEqual(
            attached,
            DockSwipe.PrivateHID.AttachedSummary(
                type: 23,
                phase: 2,
                motion: 1,
                progress: -0.75,
                flavor: 3
            )
        )
    }

    func testMacOS27HorizontalKeepsSignWhenSystemNaturalScrollIsOff() {
        let pair = DockSwipe.makePair(
            offset: 0.75,
            axis: .horizontal,
            phase: .changed,
            exitSpeed: 0,
            useIOHIDPayload: true,
            naturalScrollDirection: false
        )
        XCTAssertNil(pair.companion)
        guard let event = pair.event else {
            XCTFail("Expected dock-swipe CGEvent")
            return
        }

        XCTAssertEqual(event.type.rawValue, 30)
        let attached = DockSwipe.PrivateHID.inspectAttached(on: event)
        XCTAssertEqual(
            attached,
            DockSwipe.PrivateHID.AttachedSummary(
                type: 23,
                phase: 2,
                motion: 1,
                progress: 0.75,
                flavor: 3
            )
        )
    }

    func testMacOS27VerticalDoesNotFlipWithSystemNaturalScroll() {
        let pair = DockSwipe.makePair(
            offset: 1.0,
            axis: .vertical,
            phase: .ended,
            exitSpeed: 6.0,
            useIOHIDPayload: true,
            naturalScrollDirection: true
        )
        XCTAssertNil(pair.companion)
        guard let event = pair.event else {
            XCTFail("Expected dock-swipe CGEvent")
            return
        }

        XCTAssertEqual(event.type.rawValue, 30)
        let attached = DockSwipe.PrivateHID.inspectAttached(on: event)
        XCTAssertEqual(
            attached,
            DockSwipe.PrivateHID.AttachedSummary(
                type: 23,
                phase: 4,
                motion: 2,
                progress: 1.0,
                flavor: 3
            )
        )
    }

    func testLegacyMakePairBuildsCompanionAndFields() {
        let pair = DockSwipe.makePair(
            offset: 0.5,
            axis: .horizontal,
            phase: .changed,
            exitSpeed: 0,
            useIOHIDPayload: false
        )
        XCTAssertNotNil(pair.companion)
        guard let event = pair.event else {
            XCTFail("Expected legacy dock-swipe CGEvent")
            return
        }

        XCTAssertEqual(event.getDoubleValueField(CGEventField(rawValue: 55)!), 30, accuracy: 0.001)
        XCTAssertEqual(event.getDoubleValueField(CGEventField(rawValue: 110)!), 23, accuracy: 0.001)
        XCTAssertEqual(event.getDoubleValueField(CGEventField(rawValue: 123)!), 1, accuracy: 0.001)
        XCTAssertEqual(event.getDoubleValueField(CGEventField(rawValue: 124)!), 0.5, accuracy: 0.001)
        XCTAssertEqual(event.getDoubleValueField(CGEventField(rawValue: 132)!), 2, accuracy: 0.001)
    }
}
