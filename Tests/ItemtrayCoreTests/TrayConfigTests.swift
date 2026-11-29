import XCTest
@testable import ItemtrayCore

final class TrayConfigTests: XCTestCase {
    private func config(_ pairs: [(String, Behavior)]) -> TrayConfig {
        TrayConfig(entries: pairs.map { TrayEntry(bundleID: $0.0, behavior: $0.1) })
    }

    func testPlaceAddsMovesAndReordersWithoutDuplicates() {
        var tray = TrayConfig()
        tray.place("a", in: .always)
        tray.place("b", in: .always)
        tray.place("b", in: .always, before: "a")
        XCTAssertEqual(tray.bundleIDs(in: .always), ["b", "a"])
        tray.place("b", in: .whenBadged)
        XCTAssertEqual(tray.bundleIDs(in: .always), ["a"])
        XCTAssertEqual(tray.bundleIDs(in: .whenBadged), ["b"])
        tray.place("a", in: .always, before: "a")
        XCTAssertEqual(tray.entries.count, 2)
    }

    func testMenuBarOrderGroupsByBehaviorAndSkipsHidden() {
        let tray = config([("a", .always), ("h", .hidden), ("r", .whenRunning),
                           ("q", .whenRunning), ("n", .whenBadged)])
        XCTAssertEqual(tray.menuBarOrder(running: ["r"], badged: ["n"]), ["n", "r", "a"])
        XCTAssertEqual(tray.menuBarOrder(running: [], badged: []), ["a"])
        XCTAssertEqual(tray.menuBarOrder(running: [], badged: [], showingHidden: true), ["h", "a"])
    }

    func testAdoptingMenuBarOrderKeepsInvisibleAppsInPlace() {
        var tray = config([("a", .whenRunning), ("off", .whenRunning), ("b", .whenRunning),
                           ("c", .always), ("d", .always)])
        tray.adoptOrder(["d", "b", "c", "a"])
        XCTAssertEqual(tray.bundleIDs(in: .whenRunning), ["b", "off", "a"])
        XCTAssertEqual(tray.bundleIDs(in: .always), ["d", "c"])
    }

    func testStoreReadsTheOldAppListAndRoundTrips() throws {
        let suite = "TrayConfigTests"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = TrayConfigStore(defaults: defaults)

        defaults.set(["a"], forKey: "trayApps")
        XCTAssertEqual(store.load(), config([("a", .always)]))
        store.save(config([("b", .hidden)]))
        XCTAssertEqual(store.load(), config([("b", .hidden)]))
    }
}
