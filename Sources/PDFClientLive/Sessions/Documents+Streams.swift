import Foundation
import PDFClient
import PDFKit
import UIKit

extension Documents {
    nonisolated func search(
        _ source: PDFClient.Source,
        for query: PDFClient.Query
    ) -> AsyncThrowingStream<PDFClient.Match, Error> {
        cancellableStream { continuation in
            try await self.yieldMatches(of: query, in: source, to: continuation)
        }
    }

    nonisolated func thumbnails(
        of source: PDFClient.Source,
        _ request: PDFClient.ThumbnailRequest
    ) -> AsyncThrowingStream<PDFClient.Thumbnail, Error> {
        cancellableStream { continuation in
            try await self.yieldThumbnails(request, of: source, to: continuation)
        }
    }

    private nonisolated func cancellableStream<Element: Sendable>(
        _ produce: @escaping @Sendable (AsyncThrowingStream<Element, Error>.Continuation) async throws -> Void
    ) -> AsyncThrowingStream<Element, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await produce(continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func yieldMatches(
        of query: PDFClient.Query,
        in source: PDFClient.Source,
        to continuation: AsyncThrowingStream<PDFClient.Match, Error>.Continuation
    ) throws {
        let document = try open(source)
        var found = 0
        var selection: PDFSelection?
        while found < query.limit {
            try Task.checkCancellation()
            selection = document.findString(query.text, fromSelection: selection, withOptions: .caseInsensitive)
            guard let match = selection?.match(in: document) else { return }
            continuation.yield(match)
            found += 1
        }
    }

    private func yieldThumbnails(
        _ request: PDFClient.ThumbnailRequest,
        of source: PDFClient.Source,
        to continuation: AsyncThrowingStream<PDFClient.Thumbnail, Error>.Continuation
    ) throws {
        let document = try open(source)
        let pageIndices = request.pageIndices ?? Array(0..<document.pageCount)
        for pageIndex in pageIndices {
            try Task.checkCancellation()
            let page = try document.page(checkedAt: pageIndex)
            let imageData = try autoreleasepool { try page.thumbnailData(fitting: request.maxSize) }
            continuation.yield(PDFClient.Thumbnail(pageIndex: pageIndex, imageData: imageData))
        }
    }
}

extension PDFPage {
    private static let thumbnailJPEGQuality: CGFloat = 0.8

    func thumbnailData(fitting maxSize: CGSize) throws -> Data {
        let image = thumbnail(of: maxSize, for: .cropBox)
        guard let data = image.jpegData(compressionQuality: Self.thumbnailJPEGQuality) else {
            throw PDFClient.Error.unreadableImage
        }
        return data
    }
}

extension PDFSelection {
    func match(in document: PDFDocument) -> PDFClient.Match? {
        guard let page = pages.first else { return nil }
        return PDFClient.Match(
            pageIndex: document.index(for: page),
            text: string ?? "",
            bounds: bounds(for: page)
        )
    }
}
