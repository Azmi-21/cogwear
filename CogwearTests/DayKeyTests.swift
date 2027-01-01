import XCTest
@testable import Cogwear

final class DayKeyTests: XCTestCase {
    func testStartOfDayStable() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let noon = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 12))!
        let morning = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 1))!
        XCTAssertEqual(DayKey.startOfDay(noon, calendar: calendar), DayKey.startOfDay(morning, calendar: calendar))
    }
}
