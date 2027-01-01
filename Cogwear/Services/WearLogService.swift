import Foundation
import SwiftData

struct WearLogUndo: Equatable {
    let previous: WearEntrySnapshot?
    let day: Date
}

struct WearEntrySnapshot: Equatable {
    let id: UUID
    let day: Date
    let topID: UUID?
    let bottomID: UUID?
}

enum WearLogService {
    static func logToday(
        top: Piece?,
        bottom: Piece?,
        now: Date = .now,
        calendar: Calendar = .current,
        context: ModelContext
    ) throws -> WearLogUndo {
        let day = DayKey.startOfDay(now, calendar: calendar)
        let existing = try fetch(day: day, context: context)
        let undo = WearLogUndo(
            previous: existing.map {
                WearEntrySnapshot(id: $0.id, day: $0.day, topID: $0.top?.id, bottomID: $0.bottom?.id)
            },
            day: day
        )

        if let existing {
            existing.top = top
            existing.bottom = bottom
            existing.createdAt = now
        } else {
            context.insert(WearEntry(day: day, top: top, bottom: bottom, createdAt: now))
        }
        try context.save()
        return undo
    }

    static func undo(
        _ token: WearLogUndo,
        piecesByID: [UUID: Piece],
        context: ModelContext
    ) throws {
        let existing = try fetch(day: token.day, context: context)
        guard let previous = token.previous else {
            if let existing {
                context.delete(existing)
                try context.save()
            }
            return
        }

        if let existing {
            existing.top = previous.topID.flatMap { piecesByID[$0] }
            existing.bottom = previous.bottomID.flatMap { piecesByID[$0] }
        } else {
            let entry = WearEntry(
                id: previous.id,
                day: previous.day,
                top: previous.topID.flatMap { piecesByID[$0] },
                bottom: previous.bottomID.flatMap { piecesByID[$0] }
            )
            context.insert(entry)
        }
        try context.save()
    }

    static func fetch(day: Date, context: ModelContext) throws -> WearEntry? {
        let dayValue = day
        let descriptor = FetchDescriptor<WearEntry>(
            predicate: #Predicate { $0.day == dayValue }
        )
        return try context.fetch(descriptor).first
    }
}
