import CoreGraphics
import PDFKit

final class ImageStamp: PDFAnnotation {
    private let image: CGImage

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

    override func draw(
        with box: PDFDisplayBox,
        in context: CGContext
    ) {
        context.draw(image, in: bounds)
    }
}
