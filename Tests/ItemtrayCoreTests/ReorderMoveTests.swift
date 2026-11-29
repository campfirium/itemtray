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
            let neighbor = current.firstIndex(of: move.neighbor) ?? 0
            current.insert(move.item, at: move.side == .leftOf ? neighbor : neighbor + 1)
            moves += 1
        }
        XCTAssertEqual(current, wanted)
    }

    func testOnlyTheItemThatIsOutOfPlaceMoves() {
        XCTAssertEqual(ReorderMove.next(current: ["new", "a", "b", "c"], wanted: ["a", "b", "c", "new"]),
                       ReorderMove(item: "new", .rightOf, "c"))
        XCTAssertEqual(ReorderMove.next(current: ["a", "b", "c"], wanted: ["c", "a", "b"]),
                       ReorderMove(item: "c", .leftOf, "a"))
    }

    func testTheJustPlacedAppMovesWhenEitherWouldDo() {
        XCTAssertEqual(ReorderMove.next(current: ["a", "b"], wanted: ["b", "a"], moved: "a"),
                       ReorderMove(item: "a", .rightOf, "b"))
        XCTAssertEqual(ReorderMove.next(current: ["a", "b"], wanted: ["b", "a"], moved: "b"),
                       ReorderMove(item: "b", .leftOf, "a"))
    }
}
