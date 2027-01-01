import Foundation
import SwiftData

@Model
final class WearEntry {
    @Attribute(.unique) var id: UUID
    /// Start of calendar day in the current timezone when logged.
    var day: Date
    var createdAt: Date
    var top: Piece?
    var bottom: Piece?

    init(id: UUID = UUID(), day: Date, top: Piece?, bottom: Piece?, createdAt: Date = .now) {
        self.id = id
        self.day = day
        self.top = top
        self.bottom = bottom
        self.createdAt = createdAt
    }
}
