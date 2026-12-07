import XCTest
@testable import ControlBoxCore

final class LogitechConflictDetectorTests: XCTestCase {
    func testDetectsOptionsPlusAndPluginServiceFromDaemons() {
        let conflicts = LogitechConflictDetector.matchingConflicts(
            processNames: ["Finder", "logioptionsplus_agent", "LogiPluginService"],
            bundleIDs: ["com.apple.finder"]
        )
        XCTAssertEqual(conflicts, ["Logi Options+", "LogiPluginService"])
        XCTAssertNotNil(LogitechConflictDetector.warningMessage(for: conflicts))
    }

    func testDetectsByBundleIDAndDeduplicates() {
        let conflicts = LogitechConflictDetector.matchingConflicts(
            processNames: ["logioptionsplus", "logioptionsplus_agent"],
            bundleIDs: ["com.logi.optionsplus.app", "com.logitech.manager"]
        )
        XCTAssertEqual(conflicts, ["Logi Options+", "Logi Options"])
    }

    func testReturnsEmptyWhenNoConflictingProcessesRun() {
        let conflicts = LogitechConflictDetector.matchingConflicts(
            processNames: ["Finder", "ControlBox"],
            bundleIDs: ["com.whitesticker.controlbox"]
        )
        XCTAssertTrue(conflicts.isEmpty)
        XCTAssertNil(LogitechConflictDetector.warningMessage(for: conflicts))
    }
}
