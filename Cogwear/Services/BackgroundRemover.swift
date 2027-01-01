import UIKit
import Vision

enum BackgroundRemover {
    enum RemoverError: Error {
        case noForeground
        case renderFailed
        case unsupported
    }

    static func cutOut(from image: UIImage) async throws -> UIImage {
        guard let cgImage = image.cgImage else { throw RemoverError.renderFailed }

        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        guard let result = request.results?.first else {
            throw RemoverError.noForeground
        }

        let mask = try result.generateScaledMaskForImage(
            forInstances: result.allInstances,
            from: handler
        )

        return try render(image: cgImage, mask: mask, orientation: image.imageOrientation)
    }

    private static func render(image: CGImage, mask: CVPixelBuffer, orientation: UIImage.Orientation) throws -> UIImage {
        let width = CGFloat(image.width)
        let height = CGFloat(image.height)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: image.width,
            height: image.height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw RemoverError.renderFailed
        }

        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        let ciMask = CIImage(cvPixelBuffer: mask)
        let ciContext = CIContext(options: nil)
        guard let maskCG = ciContext.createCGImage(ciMask, from: ciMask.extent) else {
            throw RemoverError.renderFailed
        }

        context.setBlendMode(.destinationIn)
        context.draw(maskCG, in: CGRect(x: 0, y: 0, width: width, height: height))

        guard let cut = context.makeImage() else {
            throw RemoverError.renderFailed
        }
        return UIImage(cgImage: cut, scale: 1, orientation: orientation)
    }
}
