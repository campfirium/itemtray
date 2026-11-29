import XCTest
@testable import ItemtrayCore

final class ReorderMoveTests: XCTestCase {
    func testNothingToMoveWhenSharedAppsAreInOrder() {
        XCTAssertNil(ReorderMove.next(current: ["a", "x", "b"], wanted: ["a", "b", "missing"]))
        XCTAssertNil(ReorderMove.next(current: [], wanted: ["a"]))
    }

    func testRepeatedMovesReachTheWantedOrder() {
        var current = ["c", "a", "d", "b"]
        let wanted = ["a", "b", "c", "d"]
        var moves = 0
        while let move = ReorderMove.next(current: current, wanted: wanted), moves < 10 {
            current.removeAll { $0 == move.item }
            current.insert(move.item, at: current.firstIndex(of: move.before) ?? 0)
            moves += 1
        }
        XCTAssertEqual(current, wanted)
    }
}
