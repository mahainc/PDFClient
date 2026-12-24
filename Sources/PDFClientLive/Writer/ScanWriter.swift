import CoreGraphics
import CoreText
import Foundation
import ImageIO
import PDFClient

// One PDF page per image: the image fills the page, and each line is drawn over it in invisible
// text so the PDF can be searched and copied.
struct ScanWriter {
    let textFontName = "Helvetica"

    func write(
        _ pages: [PDFClient.Page],
        to destination: URL
    ) throws {
        guard !pages.isEmpty else { throw PDFClient.Error.noPages }
        guard let context = CGContext(destination as CFURL, mediaBox: nil, nil) else {
            throw PDFClient.Error.writeFailed(destination)
        }
        for page in pages {
            try draw(page, on: context)
        }
        context.closePDF()
    }

    private func draw(
        _ page: PDFClient.Page,
        on context: CGContext
    ) throws {
        let image = try UprightImage.decode(page.imageData)
        let size = page.size ?? CGSize(width: image.width, height: image.height)
        var mediaBox = CGRect(origin: .zero, size: size)
        context.beginPage(mediaBox: &mediaBox)
        context.draw(image, in: mediaBox)
        for line in page.lines {
            drawInvisibly(line, in: mediaBox, on: context)
        }
        context.endPage()
    }

    // Stretched to the line's box, so a selection in the PDF covers the words in the image.
    private func drawInvisibly(
        _ line: PDFClient.Line,
        in mediaBox: CGRect,
        on context: CGContext
    ) {
        let box = pdfBox(of: line.boundingBox, in: mediaBox)
        let text = textLine(line.text, fontSize: box.height)
        let naturalWidth = CTLineGetTypographicBounds(text, nil, nil, nil)
        guard naturalWidth > 0 else { return }
        context.saveGState()
        context.textMatrix = .identity
        context.translateBy(x: box.minX, y: box.minY)
        context.scaleBy(x: box.width / naturalWidth, y: 1)
        context.setTextDrawingMode(.invisible)
        context.textPosition = .zero
        CTLineDraw(text, context)
        context.restoreGState()
    }

    // From a top-left normalized box to PDF points, whose origin is bottom-left.
    private func pdfBox(
        of normalized: CGRect,
        in mediaBox: CGRect
    ) -> CGRect {
        CGRect(
            x: normalized.minX * mediaBox.width,
            y: (1 - normalized.maxY) * mediaBox.height,
            width: normalized.width * mediaBox.width,
            height: normalized.height * mediaBox.height
        )
    }

    private func textLine(
        _ text: String,
        fontSize: CGFloat
    ) -> CTLine {
        let font = CTFontCreateWithName(textFontName as CFString, fontSize, nil)
        let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
        return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    }
}

enum UprightImage {
    // A full-size thumbnail with the transform applied is ImageIO's way to honour the EXIF orientation.
    static func decode(_ imageData: Data) throws -> CGImage {
        guard
            let source = CGImageSourceCreateWithData(imageData as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { throw PDFClient.Error.unreadableImage }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(width, height),
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw PDFClient.Error.unreadableImage
        }
        return image
    }
}
