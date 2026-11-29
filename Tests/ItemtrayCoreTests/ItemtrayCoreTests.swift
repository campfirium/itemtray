import XCTest
@testable import ItemtrayCore

final class ItemtrayCoreTests: XCTestCase {
    func testClickHidesOnlyTheFrontmostApp() {
        XCTAssertEqual(ClickAction.resolve(isRunning: false, isFrontmost: false), .open)
        XCTAssertEqual(ClickAction.resolve(isRunning: true, isFrontmost: false), .open)
        XCTAssertEqual(ClickAction.resolve(isRunning: true, isFrontmost: true), .hide)
    }

    func testBadgesSkipEmptyEntriesAndNormalizePaths() {
        let badges = DockBadges.byPath([
            DockEntry(path: "/Applications/Mail.app/", badge: "3"),
            DockEntry(path: "/Applications/Notes.app", badge: ""),
            DockEntry(path: "/Applications/Maps.app", badge: nil),
        ])
        XCTAssertEqual(badges, [DockBadges.normalize("/Applications/Mail.app"): "3"])
    }
}
