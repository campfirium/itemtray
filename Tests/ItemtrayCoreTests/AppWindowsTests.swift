import CoreGraphics
import XCTest
@testable import ItemtrayCore

final class AppWindowsTests: XCTestCase {
    func testOnlyVisibleNormalWindowsOfTheProgramCount() {
        let has = { (pid: Int32, layer: Int, alpha: Double) in
            AppWindows.contain([[kCGWindowOwnerPID as String: pid, kCGWindowLayer as String: layer,
                                 kCGWindowAlpha as String: alpha]], ownedBy: [7])
        }
        XCTAssertTrue(has(7, 0, 1))
        XCTAssertFalse(has(8, 0, 1))
        XCTAssertFalse(has(7, 25, 1))
        XCTAssertFalse(has(7, 0, 0))
        XCTAssertFalse(AppWindows.contain([], ownedBy: [7]))
    }
}
