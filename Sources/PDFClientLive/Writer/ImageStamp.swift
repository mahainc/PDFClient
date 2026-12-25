import CoreGraphics
import PDFKit

final class ImageStamp: PDFAnnotation {
    private let image: CGImage

    private static let halfTurnDegrees = 180

    init(
        image: CGImage,
        bounds: CGRect
    ) {
        self.image = image
        super.init(bounds: bounds, forType: .stamp, withProperties: nil)
    }

    required init?(coder: NSCoder) {
        nil
    }

    // A page shown turned clockwise gets its image turned back, so the image reads upright as shown.
    override func draw(
        with box: PDFDisplayBox,
        in context: CGContext
    ) {
        let rotation = page?.rotation ?? 0
        let isSideways = !rotation.isMultiple(of: Self.halfTurnDegrees)
        let size = isSideways ? CGSize(width: bounds.height, height: bounds.width) : bounds.size
        context.saveGState()
        defer { context.restoreGState() }
        context.translateBy(x: bounds.midX, y: bounds.midY)
        context.rotate(by: CGFloat(rotation) * .pi / CGFloat(Self.halfTurnDegrees))
        context.draw(image, in: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height))
    }
}
