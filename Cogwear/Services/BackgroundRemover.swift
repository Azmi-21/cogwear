import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit
import Vision

enum BackgroundRemover {
    enum RemoverError: Error {
        case noForeground
        case renderFailed
    }

    private static let maxVisionDimension: CGFloat = 1600

    static func cutOut(from image: UIImage) async throws -> UIImage {
        try await Task.detached(priority: .userInitiated) {
            try Self.cutOutSync(from: image)
        }.value
    }

    private static func cutOutSync(from image: UIImage) throws -> UIImage {
        guard let source = image.cgImage ?? flattenedCGImage(image) else {
            throw RemoverError.renderFailed
        }

        let working = downscaleIfNeeded(source)
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: working, options: [:])
        try handler.perform([request])

        guard let observation = request.results?.first else {
            throw RemoverError.noForeground
        }

        let maskBuffer = try observation.generateScaledMaskForImage(
            forInstances: observation.allInstances,
            from: handler
        )

        guard let cut = applyMask(image: working, mask: maskBuffer) else {
            throw RemoverError.renderFailed
        }
        return UIImage(cgImage: cut, scale: image.scale, orientation: .up)
    }

    private static func applyMask(image: CGImage, mask: CVPixelBuffer) -> CGImage? {
        let ciImage = CIImage(cgImage: image)
        var maskImage = CIImage(cvPixelBuffer: mask)

        // Vision masks are often bottom-left oriented relative to CGImage.
        if abs(maskImage.extent.width - ciImage.extent.width) > 1
            || abs(maskImage.extent.height - ciImage.extent.height) > 1 {
            let scaleX = ciImage.extent.width / max(maskImage.extent.width, 1)
            let scaleY = ciImage.extent.height / max(maskImage.extent.height, 1)
            maskImage = maskImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        }

        let filter = CIFilter.blendWithMask()
        filter.inputImage = ciImage
        filter.backgroundImage = CIImage(color: .clear).cropped(to: ciImage.extent)
        filter.maskImage = maskImage

        guard let output = filter.outputImage else { return nil }
        let context = CIContext(options: [.useSoftwareRenderer: false])
        return context.createCGImage(output, from: ciImage.extent)
    }

    private static func downscaleIfNeeded(_ image: CGImage) -> CGImage {
        let longest = CGFloat(max(image.width, image.height))
        guard longest > maxVisionDimension else { return image }
        let scale = maxVisionDimension / longest
        let size = CGSize(
            width: CGFloat(image.width) * scale,
            height: CGFloat(image.height) * scale
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let rendered = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            UIImage(cgImage: image).draw(in: CGRect(origin: .zero, size: size))
        }
        return rendered.cgImage ?? image
    }

    private static func flattenedCGImage(_ image: UIImage) -> CGImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        let rendered = UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
        return rendered.cgImage
    }
}
