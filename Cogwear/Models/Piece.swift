import Foundation
import SwiftData
import SwiftUI

@Model
final class Piece {
    @Attribute(.unique) var id: UUID
    var kindRaw: String
    var code: String
    var name: String
    var brand: String?
    var cutOutFileName: String
    var originalFileName: String?
    /// Packed sRGB 0xRRGGBB
    var dominantColorHex: Int
    /// 0...1 perceptual lightness
    var lightness: Double
    var isDirty: Bool
    var isArchived: Bool
    var centerLineX: Double
    var spanWidth: Double
    var hemY: Double
    var createdAt: Date
    var isPlaceholder: Bool

    @Relationship(deleteRule: .nullify, inverse: \WearEntry.top)
    var topWearEntries: [WearEntry] = []

    @Relationship(deleteRule: .nullify, inverse: \WearEntry.bottom)
    var bottomWearEntries: [WearEntry] = []

    var kind: PieceKind {
        get { PieceKind(rawValue: kindRaw) ?? .top }
        set { kindRaw = newValue.rawValue }
    }

    var timesWorn: Int {
        switch kind {
        case .top: topWearEntries.count
        case .bottom: bottomWearEntries.count
        }
    }

    var dominantColor: Color {
        let r = Double((dominantColorHex >> 16) & 0xFF) / 255
        let g = Double((dominantColorHex >> 8) & 0xFF) / 255
        let b = Double(dominantColorHex & 0xFF) / 255
        return Color(red: r, green: g, blue: b)
    }

    init(
        id: UUID = UUID(),
        kind: PieceKind,
        code: String,
        name: String,
        brand: String? = nil,
        cutOutFileName: String,
        originalFileName: String? = nil,
        dominantColorHex: Int,
        lightness: Double,
        isDirty: Bool = false,
        isArchived: Bool = false,
        centerLineX: Double = 0.5,
        spanWidth: Double = 0.55,
        hemY: Double = 0.92,
        createdAt: Date = .now,
        isPlaceholder: Bool = false
    ) {
        self.id = id
        self.kindRaw = kind.rawValue
        self.code = code
        self.name = name
        self.brand = brand
        self.cutOutFileName = cutOutFileName
        self.originalFileName = originalFileName
        self.dominantColorHex = dominantColorHex
        self.lightness = lightness
        self.isDirty = isDirty
        self.isArchived = isArchived
        self.centerLineX = centerLineX
        self.spanWidth = spanWidth
        self.hemY = hemY
        self.createdAt = createdAt
        self.isPlaceholder = isPlaceholder
    }
}

extension Piece {
    var accessibilityLabel: String {
        var parts = ["\(kind.sectionTitle.dropLast()) \(code)", name]
        if isDirty { parts.append("dirty") }
        if isArchived { parts.append("archived") }
        return parts.joined(separator: ", ")
    }
}
