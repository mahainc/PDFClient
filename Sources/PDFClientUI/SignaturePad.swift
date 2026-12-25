import PencilKit
import SwiftUI

// A pad to sign on with a finger or the Pencil; every stroke reports the signature as a transparent PNG, nil once empty.
public struct SignaturePad: UIViewRepresentable {
    let inkColor: UIColor
    let onSign: @MainActor (Data?) -> Void

    private static let inkWidth: CGFloat = 4

    public init(
        inkColor: UIColor = .black,
        onSign: @escaping @MainActor (Data?) -> Void
    ) {
        self.inkColor = inkColor
        self.onSign = onSign
    }

    @MainActor
    public final class Coordinator: NSObject, PKCanvasViewDelegate {
        var onSign: @MainActor (Data?) -> Void

        init(onSign: @escaping @MainActor (Data?) -> Void) {
            self.onSign = onSign
        }

        public func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            onSign(canvasView.drawing.signaturePNG)
        }
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(onSign: onSign)
    }

    public func makeUIView(context: Context) -> PKCanvasView {
        let canvasView = PKCanvasView()
        canvasView.drawingPolicy = .anyInput
        canvasView.tool = PKInkingTool(.pen, color: inkColor, width: Self.inkWidth)
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        // PencilKit shows dark ink light in dark mode; a signature keeps the colour it is signed in.
        canvasView.overrideUserInterfaceStyle = .light
        canvasView.delegate = context.coordinator
        return canvasView
    }

    public func updateUIView(
        _ canvasView: PKCanvasView,
        context: Context
    ) {
        context.coordinator.onSign = onSign
    }
}

extension PKDrawing {
    private static let signatureScale: CGFloat = 3

    // Rendered in light mode, where PencilKit draws the ink in the colour it was picked in.
    var signaturePNG: Data? {
        guard !strokes.isEmpty else { return nil }
        var image: UIImage?
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            image = self.image(from: bounds, scale: Self.signatureScale)
        }
        return image?.pngData()
    }
}
