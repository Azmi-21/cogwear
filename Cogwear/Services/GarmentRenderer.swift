import UIKit

enum GarmentRenderer {
    static func render(kind: PieceKind, fill: UIColor, size: CGSize = CGSize(width: 512, height: 640)) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(fill.cgColor)

            switch kind {
            case .top:
                drawTop(in: cg, size: size)
            case .bottom:
                drawBottom(in: cg, size: size)
            }
        }
    }

    private static func drawTop(in cg: CGContext, size: CGSize) {
        let w = size.width
        let h = size.height
        let path = UIBezierPath()
        path.move(to: CGPoint(x: w * 0.28, y: h * 0.16))
        path.addLine(to: CGPoint(x: w * 0.38, y: h * 0.10))
        path.addLine(to: CGPoint(x: w * 0.50, y: h * 0.14))
        path.addLine(to: CGPoint(x: w * 0.62, y: h * 0.10))
        path.addLine(to: CGPoint(x: w * 0.72, y: h * 0.16))
        path.addLine(to: CGPoint(x: w * 0.86, y: h * 0.28))
        path.addLine(to: CGPoint(x: w * 0.74, y: h * 0.34))
        path.addLine(to: CGPoint(x: w * 0.70, y: h * 0.30))
        path.addLine(to: CGPoint(x: w * 0.70, y: h * 0.88))
        path.addLine(to: CGPoint(x: w * 0.30, y: h * 0.88))
        path.addLine(to: CGPoint(x: w * 0.30, y: h * 0.30))
        path.addLine(to: CGPoint(x: w * 0.26, y: h * 0.34))
        path.addLine(to: CGPoint(x: w * 0.14, y: h * 0.28))
        path.close()
        path.fill()
    }

    private static func drawBottom(in cg: CGContext, size: CGSize) {
        let w = size.width
        let h = size.height
        let path = UIBezierPath()
        path.move(to: CGPoint(x: w * 0.30, y: h * 0.10))
        path.addLine(to: CGPoint(x: w * 0.70, y: h * 0.10))
        path.addLine(to: CGPoint(x: w * 0.74, y: h * 0.22))
        path.addLine(to: CGPoint(x: w * 0.72, y: h * 0.92))
        path.addLine(to: CGPoint(x: w * 0.54, y: h * 0.92))
        path.addLine(to: CGPoint(x: w * 0.52, y: h * 0.40))
        path.addLine(to: CGPoint(x: w * 0.48, y: h * 0.40))
        path.addLine(to: CGPoint(x: w * 0.46, y: h * 0.92))
        path.addLine(to: CGPoint(x: w * 0.28, y: h * 0.92))
        path.addLine(to: CGPoint(x: w * 0.26, y: h * 0.22))
        path.close()
        path.fill()
    }
}
