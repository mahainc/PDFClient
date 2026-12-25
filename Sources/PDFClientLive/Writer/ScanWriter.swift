import CoreGraphics
import CoreText
import Foundation
import ImageIO
import PDFClient

// One PDF page per image, fitted into the page's size on white with its shape kept, and each line
// drawn over it in invisible text so the PDF can be searched and copied.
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
        let imageRect = fitted(CGSize(width: image.width, height: image.height), into: mediaBox)
        context.beginPage(mediaBox: &mediaBox)
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(mediaBox)
        context.draw(image, in: imageRect)
        for line in page.lines {
            drawInvisibly(line, in: imageRect, on: context)
        }
        context.endPage()
    }

    // As large as fits, centred.
    private func fitted(
        _ imageSize: CGSize,
        into box: CGRect
    ) -> CGRect {
        let scale = min(box.width / imageSize.width, box.height / imageSize.height)
        let size = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        return CGRect(
            x: box.midX - size.width / 2,
            y: box.midY - size.height / 2,
            width: size.width,
            height: size.height
        )
    }

    // Stretched to the line's box, so a selection in the PDF covers the words in the image.
    private func drawInvisibly(
        _ line: PDFClient.Line,
        in imageRect: CGRect,
        on context: CGContext
    ) {
        let box = pdfBox(of: line.boundingBox, in: imageRect)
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

    // From a box normalized to the image, top-left origin, to PDF points, whose origin is bottom-left.
    private func pdfBox(
        of normalized: CGRect,
        in imageRect: CGRect
    ) -> CGRect {
        CGRect(
            x: imageRect.minX + normalized.minX * imageRect.width,
            y: imageRect.minY + (1 - normalized.maxY) * imageRect.height,
            width: normalized.width * imageRect.width,
            height: normalized.height * imageRect.height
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
