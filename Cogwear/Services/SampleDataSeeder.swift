import Foundation
import SwiftData
import UIKit

enum SampleDataSeeder {
    private static let seededKey = "cogwear.didSeedPlaceholders"

    static func seedIfNeeded(in context: ModelContext) {
        if UserDefaults.standard.bool(forKey: seededKey) { return }

        let descriptor = FetchDescriptor<Piece>()
        let count = (try? context.fetchCount(descriptor)) ?? 0
        guard count == 0 else {
            UserDefaults.standard.set(true, forKey: seededKey)
            return
        }

        let samples: [(PieceKind, String, String, UIColor, Double, Double)] = [
            (.top, "TP-01", "White Tee", UIColor(red: 0.91, green: 0.90, blue: 0.88, alpha: 1), 0.90, 0.62),
            (.top, "TP-02", "Navy Knit", UIColor(red: 0.11, green: 0.16, blue: 0.27, alpha: 1), 0.22, 0.58),
            (.top, "TP-03", "Clay Shirt", UIColor(red: 0.70, green: 0.45, blue: 0.34, alpha: 1), 0.48, 0.60),
            (.bottom, "BT-01", "Charcoal Trouser", UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1), 0.20, 0.48),
            (.bottom, "BT-02", "Stone Chino", UIColor(red: 0.76, green: 0.72, blue: 0.64, alpha: 1), 0.72, 0.50),
            (.bottom, "BT-03", "Ink Denim", UIColor(red: 0.10, green: 0.14, blue: 0.20, alpha: 1), 0.18, 0.46)
        ]

        for sample in samples {
            let image = GarmentRenderer.render(kind: sample.0, fill: sample.3)
            let fileName = ImageStore.makeFileName(prefix: sample.1.lowercased())
            try? ImageStore.save(image, fileName: fileName)
            let hex = sample.3.rgbHex
            let piece = Piece(
                kind: sample.0,
                code: sample.1,
                name: sample.2,
                cutOutFileName: fileName,
                dominantColorHex: hex,
                lightness: sample.4,
                spanWidth: sample.5,
                hemY: sample.0 == .top ? 0.90 : 0.94,
                isPlaceholder: true
            )
            context.insert(piece)
        }

        try? context.save()
        UserDefaults.standard.set(true, forKey: seededKey)
    }

    static func removePlaceholders(in context: ModelContext) throws {
        let descriptor = FetchDescriptor<Piece>(predicate: #Predicate { $0.isPlaceholder })
        let placeholders = try context.fetch(descriptor)
        for piece in placeholders {
            ImageStore.delete(fileName: piece.cutOutFileName)
            ImageStore.delete(fileName: piece.originalFileName)
            context.delete(piece)
        }
        try context.save()
    }
}

private extension UIColor {
    var rgbHex: Int {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Int(r * 255) << 16) | (Int(g * 255) << 8) | Int(b * 255)
    }
}
