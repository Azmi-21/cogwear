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
        guard let data = image.pngData() else {
            throw StoreError.encodeFailed
        }
        try data.write(to: url, options: .atomic)
        return fileName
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
