import ItemtrayCore
import XCTest

final class DragProgressTests: XCTestCase {
    func testOnePlaceTowardTheGoalCounts() {
        XCTAssertTrue(DragProgress.isCloser(before: 1576, after: 1538, goal: 1446))
    }

    func testNoMovementOrTheWrongWayDoesNot() {
        XCTAssertFalse(DragProgress.isCloser(before: 1462, after: 1462, goal: 1408))
        XCTAssertFalse(DragProgress.isCloser(before: 1462, after: 1500, goal: 1408))
    }
}
