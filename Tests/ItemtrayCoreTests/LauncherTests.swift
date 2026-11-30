import XCTest
@testable import ItemtrayCore

final class LauncherTests: XCTestCase {
    func testOnlyAppsWithoutIdentifierAreLaunchers() {
        XCTAssertTrue(Launcher.isLauncher(key: "/Users/x/Applications/Tool DEV.app"))
        XCTAssertFalse(Launcher.isLauncher(key: "com.apple.finder"))
        XCTAssertFalse(Launcher.isLauncher(key: "/tmp/target/debug/tool"))
    }

    func testTracksBareProgramsAndSimilarNamesOnly() {
        let can = { Launcher.canTrack(name: $0, hasIdentifier: $1, launcherName: "Sandtablet DEV") }
        XCTAssertTrue(can("sandtablet", false))
        XCTAssertTrue(can("other-tool", false))
        XCTAssertTrue(can("Sandtablet", true))
        XCTAssertFalse(can("Safari", true))
    }

    func testTrackedProgramIsFollowedToAnotherPath() {
        let moved = { Launcher.isMoved(target: "/v/target/debug/tool", to: $0) }
        XCTAssertTrue(moved("/v/target-dev-app/debug/tool"))
        XCTAssertFalse(moved("/v/target/debug/tool"))
        XCTAssertFalse(moved("/v/target-dev-app/debug/other"))
        XCTAssertFalse(moved("com.example.tool"))
    }

    func testTargetSurvivesMovingAndMakesTheLauncherRunning() {
        var tray = TrayConfig()
        tray.place("/a.app", in: .whenRunning)
        tray.track("/bin/a", for: "/a.app")
        tray.place("/a.app", in: .always)
        XCTAssertEqual(tray.target(of: "/a.app"), "/bin/a")
        XCTAssertEqual(tray.running(["/bin/a"]), ["/bin/a", "/a.app"])
        tray.track(nil, for: "/a.app")
        XCTAssertEqual(tray.running(["/bin/a"]), ["/bin/a"])
    }
}
