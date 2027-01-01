import XCTest
import SwiftData
@testable import Cogwear

final class WearLogServiceTests: XCTestCase {
    func testLoggingSameDayReplacesAndUndoRestores() throws {
        let container = try ModelContainer(
            for: Piece.self, WearEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)

        let topA = Piece(kind: .top, code: "TP-01", name: "A", cutOutFileName: "a.png", dominantColorHex: 1, lightness: 0.8)
        let topB = Piece(kind: .top, code: "TP-02", name: "B", cutOutFileName: "b.png", dominantColorHex: 2, lightness: 0.2)
        let bottom = Piece(kind: .bottom, code: "BT-01", name: "C", cutOutFileName: "c.png", dominantColorHex: 3, lightness: 0.2)
        context.insert(topA)
        context.insert(topB)
        context.insert(bottom)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let day = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 9))!

        let first = try WearLogService.logToday(
            top: topA,
            bottom: bottom,
            now: day,
            calendar: calendar,
            context: context
        )
        XCTAssertNil(first.previous)

        let second = try WearLogService.logToday(
            top: topB,
            bottom: bottom,
            now: day.addingTimeInterval(3600),
            calendar: calendar,
            context: context
        )
        XCTAssertEqual(second.previous?.topID, topA.id)

        let fetched = try WearLogService.fetch(day: DayKey.startOfDay(day, calendar: calendar), context: context)
        XCTAssertEqual(fetched?.top?.id, topB.id)

        let map = Dictionary(uniqueKeysWithValues: [topA, topB, bottom].map { ($0.id, $0) })
        try WearLogService.undo(second, piecesByID: map, context: context)
        let restored = try WearLogService.fetch(day: DayKey.startOfDay(day, calendar: calendar), context: context)
        XCTAssertEqual(restored?.top?.id, topA.id)
    }
}
