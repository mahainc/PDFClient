import PDFKit
import SwiftUI
import os

private let stampPlacementLog = Logger(subsystem: "PDFClientUI", category: "StampPlacement")

public struct PDFPageLocation: Sendable, Hashable {
    public let url: URL
    public let pageIndex: Int

    public init(
        url: URL,
        pageIndex: Int
    ) {
        self.url = url
        self.pageIndex = pageIndex
    }
}

// One page with an image to drag and pinch into place; each placement is reported in the page's own points.
public struct PDFStampPlacementView: View {
    let page: PDFPageLocation
    let imageData: Data
    let onPlace: @MainActor (CGRect) -> Void

    @State private var placement: Placement?
    @GestureState private var change = PlacementChange()

    private static let renderedLongSide: CGFloat = 1600
    private static let outlineDash: [CGFloat] = [6, 4]

    public init(
        page: PDFPageLocation,
        imageData: Data,
        onPlace: @escaping @MainActor (CGRect) -> Void
    ) {
        self.page = page
        self.imageData = imageData
        self.onPlace = onPlace
    }

    struct Placement {
        let shownPage: ShownPage
        let pageImage: UIImage
        let stampImage: UIImage
        var box: StampBox
    }

    public var body: some View {
        Group {
            if let placement {
                placedPage(placement)
            } else {
                Color.clear
            }
        }
        .task(id: page) { load() }
    }

    private func placedPage(_ placement: Placement) -> some View {
        Color.clear
            .aspectRatio(placement.shownPage.size, contentMode: .fit)
            .overlay { Image(uiImage: placement.pageImage).resizable() }
            .overlay {
                GeometryReader { proxy in
                    stamp(placement, in: proxy.size)
                }
            }
    }

    private func stamp(
        _ placement: Placement,
        in size: CGSize
    ) -> some View {
        let frame = change.applied(to: placement.box, in: size).frame
        return Image(uiImage: placement.stampImage)
            .resizable()
            .frame(width: frame.width * size.width, height: frame.height * size.height)
            .overlay {
                Rectangle()
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: Self.outlineDash))
                    .foregroundStyle(.tint)
            }
            .contentShape(Rectangle())
            .position(x: frame.midX * size.width, y: frame.midY * size.height)
            .gesture(placementGesture(of: placement.box, in: size))
    }

    private func placementGesture(
        of box: StampBox,
        in size: CGSize
    ) -> some Gesture {
        DragGesture()
            .simultaneously(with: MagnifyGesture())
            .updating($change) { value, change, _ in
                change = PlacementChange(value)
            }
            .onEnded { value in
                commit(PlacementChange(value).applied(to: box, in: size))
            }
    }

    private func commit(_ box: StampBox) {
        placement?.box = box
        reportPlacement()
    }

    private func load() {
        placement = Placement(page: page, imageData: imageData, renderedLongSide: Self.renderedLongSide)
        if placement == nil {
            stampPlacementLog.error("Page \(page.pageIndex, privacy: .public) or the stamp image could not be read")
        }
        reportPlacement()
    }

    private func reportPlacement() {
        guard let placement else { return }
        onPlace(placement.shownPage.pageRect(for: placement.box.frame))
    }
}

// What a drag and a pinch in progress do to the box.
struct PlacementChange: Equatable {
    var translation: CGSize = .zero
    var factor: CGFloat = 1

    init() {}

    init(_ value: SimultaneousGesture<DragGesture, MagnifyGesture>.Value) {
        translation = value.first?.translation ?? .zero
        factor = value.second?.magnification ?? 1
    }

    func applied(
        to box: StampBox,
        in size: CGSize
    ) -> StampBox {
        box.moved(by: translation.fraction(of: size)).scaled(by: factor)
    }
}

extension PDFStampPlacementView.Placement {
    @MainActor
    init?(
        page location: PDFPageLocation,
        imageData: Data,
        renderedLongSide: CGFloat
    ) {
        // A page only weakly holds its document, so the document stays alive while the page is drawn.
        guard
            let document = PDFDocument(url: location.url),
            let page = document.page(at: location.pageIndex),
            let stampImage = UIImage(data: imageData)
        else { return nil }
        let shownPage = ShownPage(page)
        let scale = renderedLongSide / max(shownPage.size.width, shownPage.size.height)
        let renderedSize = CGSize(width: shownPage.size.width * scale, height: shownPage.size.height * scale)
        self.init(
            shownPage: shownPage,
            pageImage: page.thumbnail(of: renderedSize, for: .mediaBox),
            stampImage: stampImage,
            box: StampBox(imageSize: stampImage.size, pageSize: shownPage.size)
        )
    }
}

extension CGSize {
    // Before the view has a size, nothing has moved.
    fileprivate func fraction(of size: CGSize) -> CGSize {
        guard size.width > 0, size.height > 0 else { return .zero }
        return CGSize(width: width / size.width, height: height / size.height)
    }
}
