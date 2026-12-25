import PDFKit
import SwiftUI
import os

private let pdfPagesLog = Logger(subsystem: "PDFClientUI", category: "PDFPages")

public struct PDFPageJump: Sendable, Equatable {
    public let pageIndex: Int
    public let id: UUID

    public init(
        pageIndex: Int,
        id: UUID = UUID()
    ) {
        self.pageIndex = pageIndex
        self.id = id
    }
}

// PDFKit's own pager: the pages scroll top to bottom at the width of the view, under a floating header.
public struct PDFPagesView: UIViewRepresentable {
    let url: URL
    let topInset: CGFloat
    let jump: PDFPageJump?

    public init(
        url: URL,
        topInset: CGFloat = 0,
        jump: PDFPageJump? = nil
    ) {
        self.url = url
        self.topInset = topInset
        self.jump = jump
    }

    public final class Coordinator {
        var appliedJumpID: UUID?
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    public func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = PDFDocument(url: url)
        insetPages(of: view)
        return view
    }

    public func updateUIView(
        _ view: PDFView,
        context: Context
    ) {
        if view.document?.documentURL != url {
            view.document = PDFDocument(url: url)
        }
        guard let jump, jump.id != context.coordinator.appliedJumpID else { return }
        context.coordinator.appliedJumpID = jump.id
        guard let page = view.document?.page(at: jump.pageIndex) else {
            pdfPagesLog.error("The PDF has no page \(jump.pageIndex, privacy: .public) to jump to")
            return
        }
        view.go(to: page)
    }

    private func insetPages(of view: PDFView) {
        guard let scrollView = view.pagesScrollView else {
            pdfPagesLog.error("PDFView has no scroll view; the first page starts under the header")
            return
        }
        scrollView.contentInset.top = topInset
    }
}

extension PDFView {
    fileprivate var pagesScrollView: UIScrollView? {
        subviews.lazy.compactMap { $0 as? UIScrollView }.first
    }
}
