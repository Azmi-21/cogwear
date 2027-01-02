import Foundation
import UIKit

enum ImageStore {
    private static var root: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("GarmentImages", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func url(for fileName: String) -> URL {
        root.appendingPathComponent(fileName)
    }

    static func loadUIImage(fileName: String) -> UIImage? {
        UIImage(contentsOfFile: url(for: fileName).path)
    }

    @discardableResult
    static func save(_ image: UIImage, fileName: String) throws -> String {
        let url = url(for: fileName)
        let normalized = normalizeForWheel(image)
        guard let data = normalized.pngData() else {
            throw StoreError.encodeFailed
        }
        try data.write(to: url, options: .atomic)
        return fileName
    }

    /// Fit any cut-out into a shared transparent canvas so wheel slots stay consistent.
    static func normalizeForWheel(_ image: UIImage, canvas: CGFloat = 1024) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let size = CGSize(width: canvas, height: canvas)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let fitted = aspectFit(image.size, in: size, padding: canvas * 0.06)
            image.draw(in: fitted)
        }
    }

    private static func aspectFit(_ source: CGSize, in bounds: CGSize, padding: CGFloat) -> CGRect {
        let maxW = max(bounds.width - padding * 2, 1)
        let maxH = max(bounds.height - padding * 2, 1)
        let scale = min(maxW / max(source.width, 1), maxH / max(source.height, 1))
        let w = source.width * scale
        let h = source.height * scale
        return CGRect(
            x: (bounds.width - w) / 2,
            y: (bounds.height - h) / 2,
            width: w,
            height: h
        )
    }

    static func delete(fileName: String?) {
        guard let fileName else { return }
        try? FileManager.default.removeItem(at: url(for: fileName))
    }

    static func makeFileName(prefix: String) -> String {
        "\(prefix)-\(UUID().uuidString.lowercased()).png"
    }

    enum StoreError: Error {
        case encodeFailed
    }
}
