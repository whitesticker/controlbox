import XCTest
@testable import ControlBoxCore

final class ConfigBackupTests: XCTestCase {
    func testCaptureFiltersKeysAndRoundTripsJSONBlobsAndPrimitives() throws {
        let nested = try JSONEncoder().encode(["enabled": true])
        let source: [String: Any] = [
            "controlbox.hideDockIcon": true,
            "controlbox.controlCenter.order": ["caffeinate", "darkMode", "display"],
            "controlbox.controlCenter.lastCaffeinateDuration": 3600,
            "controlbox.nightShift.v1": nested,
            "com.local.top.history.barSeconds": ["cpu": 60.0],
            "controlbox.legacyMigrated": true,
            "controlbox.controlCenter.migratedDarkMode": true,
            "NSWindow Frame Main": "0 0 800 600"
        ]

        let backup = ConfigBackup.capture(from: source, appVersion: "0.1.58")
        XCTAssertNil(backup.entries["controlbox.legacyMigrated"])
        XCTAssertNil(backup.entries["controlbox.controlCenter.migratedDarkMode"])
        XCTAssertNil(backup.entries["NSWindow Frame Main"])
        XCTAssertEqual(backup.entries["controlbox.hideDockIcon"], .bool(true))
        XCTAssertEqual(backup.entries["controlbox.controlCenter.order"], .stringArray(["caffeinate", "darkMode", "display"]))
        XCTAssertEqual(backup.entries["controlbox.controlCenter.lastCaffeinateDuration"], .int(3600))
        XCTAssertEqual(backup.entries["com.local.top.history.barSeconds"], .stringDoubleMap(["cpu": 60.0]))
        if case .jsonData(.object(let obj)) = backup.entries["controlbox.nightShift.v1"] {
            XCTAssertEqual(obj["enabled"], .bool(true))
        } else {
            XCTFail("Expected JSON blob to be stored readably as jsonData")
        }

        let data = try backup.encodeJSON()
        let decoded = try ConfigBackup.decodeJSON(data)
        XCTAssertEqual(decoded.schemaVersion, ConfigBackup.currentSchemaVersion)
        XCTAssertEqual(decoded.appVersion, "0.1.58")
        XCTAssertEqual(decoded.entries, backup.entries)
    }

    func testApplyReplacesControlBoxKeysWithoutTouchingUnrelatedDefaults() throws {
        let suiteName = "com.whitesticker.controlbox.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(true, forKey: "controlbox.staleKey")
        defaults.set("keep-me", forKey: "NSUnrelatedKey")

        let backup = ConfigBackup(
            appVersion: "0.1.58",
            entries: [
                "controlbox.hideDockIcon": .bool(true),
                "com.local.top.menuBarEnabled": .bool(true)
            ]
        )

        let count = backup.apply(to: defaults, bundleIdentifier: suiteName)
        XCTAssertEqual(count, 2)
        XCTAssertNil(defaults.object(forKey: "controlbox.staleKey"))
        XCTAssertTrue(defaults.bool(forKey: "controlbox.hideDockIcon"))
        XCTAssertTrue(defaults.bool(forKey: "com.local.top.menuBarEnabled"))
        XCTAssertEqual(defaults.string(forKey: "NSUnrelatedKey"), "keep-me")
    }

    func testRejectsFutureSchemaVersion() throws {
        let future = ConfigBackup(schemaVersion: 99, appVersion: "9.0.0", entries: [:])
        let data = try future.encodeJSON()
        XCTAssertThrowsError(try ConfigBackup.decodeJSON(data)) { error in
            XCTAssertEqual(error as? ConfigBackupError, .unsupportedVersion(99))
        }
    }
}
