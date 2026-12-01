import XCTest
@testable import ItemTrayCore

final class UpdateChoiceTests: XCTestCase {
    func testEachChoiceSurvivesTheUpdatersSwitches() {
        for choice in UpdateChoice.allCases {
            XCTAssertEqual(UpdateChoice(checks: choice.checks, installs: choice.installs), choice)
        }
    }

    func testInstallingMeansNothingWhileChecksAreOff() {
        XCTAssertEqual(UpdateChoice(checks: false, installs: true), .off)
    }
}
