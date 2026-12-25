import CoreGraphics

// Where a stamp sits on the shown page, in fractions of it; the image keeps its shape at any width.
struct StampBox: Equatable {
    private(set) var center: CGPoint
    private(set) var width: CGFloat
    // The box's height fraction for each unit of width fraction.
    let heightPerWidth: CGFloat

    static let startWidth: CGFloat = 0.4
    static let minimumWidth: CGFloat = 0.1
    private static let pageCenter = CGPoint(x: 0.5, y: 0.5)

    init(
        imageSize: CGSize,
        pageSize: CGSize
    ) {
        let imageAspect = imageSize.height / imageSize.width
        let pageAspect = pageSize.width / pageSize.height
        heightPerWidth = imageAspect * pageAspect
        center = Self.pageCenter
        width = Self.startWidth
        let kept = keptOnPage()
        center = kept.center
        width = kept.width
    }

    var frame: CGRect {
        let height = width * heightPerWidth
        return CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
    }

    func moved(by translation: CGSize) -> StampBox {
        var box = self
        box.center = CGPoint(x: center.x + translation.width, y: center.y + translation.height)
        return box.keptOnPage()
    }

    func scaled(by factor: CGFloat) -> StampBox {
        var box = self
        box.width = width * factor
        return box.keptOnPage()
    }

    // As wide as the page, or as wide as fits its height.
    private var maximumWidth: CGFloat {
        min(1, 1 / heightPerWidth)
    }

    // Kept whole on the page: the width within its limits, then the centre pulled in from the edges.
    private func keptOnPage() -> StampBox {
        var box = self
        box.width = min(max(width, min(Self.minimumWidth, maximumWidth)), maximumWidth)
        let halfWidth = box.width / 2
        let halfHeight = box.width * heightPerWidth / 2
        box.center = CGPoint(
            x: min(max(center.x, halfWidth), 1 - halfWidth),
            y: min(max(center.y, halfHeight), 1 - halfHeight)
        )
        return box
    }
}
