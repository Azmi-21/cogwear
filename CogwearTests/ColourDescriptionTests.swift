import XCTest
@testable import Cogwear

final class ColourDescriptionTests: XCTestCase {
    func testLightOverDark() {
        XCTAssertEqual(ColourDescription.describe(topLightness: 0.8, bottomLightness: 0.2), "light over dark")
    }

    func testAllDark() {
        XCTAssertEqual(ColourDescription.describe(topLightness: 0.2, bottomLightness: 0.1), "all dark")
    }

    func testTonal() {
        XCTAssertEqual(ColourDescription.describe(topLightness: 0.7, bottomLightness: 0.72), "tonal")
    }
}
