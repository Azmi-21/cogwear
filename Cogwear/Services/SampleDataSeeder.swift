import Foundation
import SwiftData
import UIKit

/// Demo closet from the Hunting Tooth Claude artifact (`Reference/artifact/app.js`).
enum SampleDataSeeder {
    private static let seededKey = "cogwear.didSeedPlaceholders.v2"

    private struct DemoSpec {
        let kind: PieceKind
        let code: String
        let name: String
        let brand: String?
        let hex: Int
        let lightness: Double
        let span: Double
        let hemY: Double
        let centerX: Double
    }

    private static let demos: [DemoSpec] = [
        .init(kind: .top, code: "KN-01", name: "Zip cardigan, charcoal rib", brand: "JW Anderson × Uniqlo", hex: 0x4A4A50, lightness: 0.24, span: 0.62, hemY: 0.92, centerX: 0.527),
        .init(kind: .top, code: "HD-01", name: "Zip hoodie, navy", brand: "Tommy Hilfiger", hex: 0x2C3047, lightness: 0.21, span: 0.62, hemY: 0.92, centerX: 0.50),
        .init(kind: .top, code: "TS-02", name: "Half-zip, black rib", brand: nil, hex: 0x151515, lightness: 0.04, span: 0.60, hemY: 0.95, centerX: 0.50),
        .init(kind: .top, code: "KN-02", name: "Half-zip, brown", brand: "Le 31", hex: 0x5B3B2D, lightness: 0.26, span: 0.64, hemY: 0.95, centerX: 0.50),
        .init(kind: .top, code: "PO-01", name: "Striped polo, red", brand: nil, hex: 0xA81D1E, lightness: 0.34, span: 0.66, hemY: 0.92, centerX: 0.46),
        .init(kind: .top, code: "OS-01", name: "Crewneck knit, black", brand: nil, hex: 0x242328, lightness: 0.13, span: 0.62, hemY: 0.92, centerX: 0.52),
        .init(kind: .top, code: "KN-03", name: "Knit polo, grey", brand: "H&M", hex: 0x6A6660, lightness: 0.35, span: 0.58, hemY: 0.92, centerX: 0.44),
        .init(kind: .bottom, code: "CG-01", name: "Cargo pant, brown", brand: nil, hex: 0x5D4638, lightness: 0.31, span: 0.62, hemY: 0.94, centerX: 0.50),
        .init(kind: .bottom, code: "DN-01", name: "Wide jean, indigo", brand: nil, hex: 0x2A3A68, lightness: 0.22, span: 0.50, hemY: 0.94, centerX: 0.45),
        .init(kind: .bottom, code: "EZ-02", name: "Drawstring trouser, black", brand: nil, hex: 0x2B2827, lightness: 0.16, span: 0.63, hemY: 0.94, centerX: 0.477),
        .init(kind: .bottom, code: "EZ-01", name: "Easy pant, washed navy", brand: nil, hex: 0x3C3D4A, lightness: 0.23, span: 0.47, hemY: 0.94, centerX: 0.508)
    ]

    static func seedIfNeeded(in context: ModelContext) {
        if UserDefaults.standard.bool(forKey: seededKey) { return }

        let descriptor = FetchDescriptor<Piece>()
        let count = (try? context.fetchCount(descriptor)) ?? 0
        if count > 0 {
            UserDefaults.standard.set(true, forKey: seededKey)
            return
        }

        for demo in demos {
            guard let image = loadBundled(code: demo.code) else { continue }
            let fileName = ImageStore.makeFileName(prefix: demo.code.lowercased())
            try? ImageStore.save(image, fileName: fileName)
            context.insert(Piece(
                kind: demo.kind,
                code: demo.code,
                name: demo.name,
                brand: demo.brand,
                cutOutFileName: fileName,
                dominantColorHex: demo.hex,
                lightness: demo.lightness,
                centerLineX: demo.centerX,
                spanWidth: demo.span,
                hemY: demo.hemY,
                isPlaceholder: true
            ))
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

    private static func loadBundled(code: String) -> UIImage? {
        if let url = Bundle.main.url(forResource: code, withExtension: "png", subdirectory: "SampleGarments")
            ?? Bundle.main.url(forResource: code, withExtension: "png") {
            return UIImage(contentsOfFile: url.path)
        }
        return nil
    }
}
