import CoreGraphics
import PDFKit

// A page as the reader sees it: its media box turned clockwise by its rotation.
struct ShownPage: Equatable {
    let mediaBox: CGRect
    let rotation: Int

    private static let fullTurn = 360
    private static let quarterTurn = 90

    init(
        mediaBox: CGRect,
        rotation: Int
    ) {
        self.mediaBox = mediaBox
        self.rotation = (rotation % Self.fullTurn + Self.fullTurn) % Self.fullTurn
    }

    @MainActor
    init(_ page: PDFPage) {
        self.init(mediaBox: page.bounds(for: .mediaBox), rotation: page.rotation)
    }

    var size: CGSize {
        let size = mediaBox.size
        return isTurnedSideways ? CGSize(width: size.height, height: size.width) : size
    }

    // A frame in fractions of the shown page, top left origin, to the page's own points.
    func pageRect(for frame: CGRect) -> CGRect {
        let corner = pagePoint(CGPoint(x: frame.minX, y: frame.minY))
        let oppositeCorner = pagePoint(CGPoint(x: frame.maxX, y: frame.maxY))
        return CGRect(
            x: min(corner.x, oppositeCorner.x),
            y: min(corner.y, oppositeCorner.y),
            width: abs(oppositeCorner.x - corner.x),
            height: abs(oppositeCorner.y - corner.y)
        )
    }

    // The shown page's fractions (x right, y down) as a fraction of the media box's width and height (y up).
    private func pagePoint(_ shown: CGPoint) -> CGPoint {
        let fraction: CGPoint
        switch rotation / Self.quarterTurn {
            case 1: fraction = CGPoint(x: shown.y, y: shown.x)
            case 2: fraction = CGPoint(x: 1 - shown.x, y: shown.y)
            case 3: fraction = CGPoint(x: 1 - shown.y, y: 1 - shown.x)
            default: fraction = CGPoint(x: shown.x, y: 1 - shown.y)
        }
        return CGPoint(
            x: mediaBox.minX + fraction.x * mediaBox.width,
            y: mediaBox.minY + fraction.y * mediaBox.height
        )
    }

    private var isTurnedSideways: Bool {
        rotation % (Self.quarterTurn * 2) != 0
    }
}
