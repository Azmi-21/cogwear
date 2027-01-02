import UIKit

struct GarmentAnalysis: Sendable {
    var kind: PieceKind
    var dominantColorHex: Int
    var lightness: Double
    var centerLineX: Double
    var spanWidth: Double
    var hemY: Double
}

enum GarmentAnalyzer {
    static func analyze(_ image: UIImage) -> GarmentAnalysis {
        let kind = guessKind(image)
        let metrics = colourMetrics(image)
        let anchors = measureAnchors(image)
        return GarmentAnalysis(
            kind: kind,
            dominantColorHex: metrics.hex,
            lightness: metrics.lightness,
            centerLineX: anchors.centerX,
            spanWidth: anchors.span,
            hemY: anchors.hemY
        )
    }

    private static func guessKind(_ image: UIImage) -> PieceKind {
        let ratio = image.size.height / max(image.size.width, 1)
        return ratio > 1.25 ? .bottom : .top
    }

    private static func colourMetrics(_ image: UIImage) -> (hex: Int, lightness: Double) {
        guard let cgImage = image.cgImage else { return (0x888888, 0.5) }
        let width = 32
        let height = 32
        var data = [UInt8](repeating: 0, count: width * height * 4)
        guard let ctx = CGContext(
            data: &data,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return (0x888888, 0.5)
        }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var rSum = 0.0, gSum = 0.0, bSum = 0.0, wSum = 0.0
        for i in stride(from: 0, to: data.count, by: 4) {
            let a = Double(data[i + 3]) / 255
            guard a > 0.18 else { continue }
            rSum += Double(data[i]) * a
            gSum += Double(data[i + 1]) * a
            bSum += Double(data[i + 2]) * a
            wSum += a
        }
        guard wSum > 0 else { return (0x888888, 0.5) }
        let r = rSum / wSum / 255
        let g = gSum / wSum / 255
        let b = bSum / wSum / 255
        let hex = (Int(r * 255) << 16) | (Int(g * 255) << 8) | Int(b * 255)
        let lightness = 0.2126 * r + 0.7152 * g + 0.0722 * b
        return (hex, lightness)
    }

    private static func measureAnchors(_ image: UIImage) -> (centerX: Double, span: Double, hemY: Double) {
        guard let cgImage = image.cgImage else { return (0.5, 0.55, 0.9) }
        let width = cgImage.width
        let height = cgImage.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        guard let ctx = CGContext(
            data: &data,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return (0.5, 0.55, 0.9)
        }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var minX = width, maxX = 0, maxY = 0
        var weightedX = 0.0, weight = 0.0
        for y in 0..<height {
            for x in 0..<width {
                let a = data[(y * width + x) * 4 + 3]
                guard a > 40 else { continue }
                minX = min(minX, x)
                maxX = max(maxX, x)
                maxY = max(maxY, y)
                weightedX += Double(x) * Double(a)
                weight += Double(a)
            }
        }
        guard weight > 0, maxX > minX else { return (0.5, 0.55, 0.9) }
        let centerX = (weightedX / weight) / Double(width)
        let span = Double(maxX - minX) / Double(width)
        let hemY = Double(maxY) / Double(height)
        return (centerX, min(max(span, 0.25), 0.95), min(max(hemY, 0.5), 0.98))
    }
}
