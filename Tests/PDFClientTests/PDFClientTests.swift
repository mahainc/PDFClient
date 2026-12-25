import CoreGraphics
import Dependencies
import Foundation
import PDFClient
import PDFClientLive
import PDFKit
import Testing
import UIKit

@Suite("PDFClient live")
struct PDFClientLiveTests {
    let client = PDFClient.liveValue
    let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    @Test func makeWritesOnePagePerImageWithItsText() async throws {
        let source = try await makeScan(pageCount: 2)
        let properties = try await client.properties(source)
        let text = try await client.text(source)
        #expect(properties.pageCount == 2)
        #expect(text[0].contains(Fixture.lineText(onPage: 0)))
        #expect(text[1].contains(Fixture.lineText(onPage: 1)))
    }

    @Test func makeRejectsNoPages() async throws {
        await #expect(throws: PDFClient.Error.noPages) {
            try await client.make([], file("empty"))
        }
    }

    @Test func searchFindsTheOCRLine() async throws {
        let source = try await makeScan(pageCount: 3)
        let matches = try await collect(client.search(source, PDFClient.Query(text: "page 2")))
        #expect(matches.map(\.pageIndex) == [2])
    }

    @Test func searchStopsAtTheLimit() async throws {
        let source = try await makeScan(pageCount: 3)
        let matches = try await collect(client.search(source, PDFClient.Query(text: "Invoice", limit: 2)))
        #expect(matches.map(\.pageIndex) == [0, 1])
    }

    @Test func thumbnailsStreamOnePerPage() async throws {
        let source = try await makeScan(pageCount: 2)
        let request = PDFClient.ThumbnailRequest(maxSize: CGSize(width: 60, height: 80))
        let thumbnails = try await collect(client.thumbnails(source, request))
        #expect(thumbnails.map(\.pageIndex) == [0, 1])
        #expect(thumbnails.allSatisfy { UIImage(data: $0.imageData) != nil })
    }

    @Test func mergeKeepsEveryPageInOrder() async throws {
        let first = try await makeScan(pageCount: 1, name: "first")
        let second = try await makeScan(pageCount: 2, name: "second")
        let merged = file("merged")
        try await client.merge([first, second], merged)
        let text = try await client.text(PDFClient.Source(url: merged))
        #expect(text.count == 3)
        #expect(text[2].contains(Fixture.lineText(onPage: 1)))
    }

    @Test func extractKeepsOnlyTheChosenPages() async throws {
        let source = try await makeScan(pageCount: 3)
        let extracted = file("extracted")
        try await client.extract(source, [2, 0], extracted)
        let text = try await client.text(PDFClient.Source(url: extracted))
        #expect(text.count == 2)
        #expect(text[0].contains(Fixture.lineText(onPage: 2)))
    }

    @Test func editDeletesMovesAndRotates() async throws {
        let source = try await makeScan(pageCount: 3)
        let edited = file("edited")
        let operations: [PDFClient.Edit] = [
            .delete(pageIndex: 0), .move(from: 1, to: 0), .rotate(pageIndex: 0, by: .quarter),
        ]
        try await client.edit(source, operations, edited)
        let document = try #require(PDFDocument(url: edited))
        #expect(document.pageCount == 2)
        #expect(document.page(at: 0)?.string?.contains(Fixture.lineText(onPage: 2)) == true)
        #expect(document.page(at: 0)?.rotation == PDFClient.Rotation.quarter.rawValue)
    }

    @Test func editRejectsAPageOutOfRange() async throws {
        let source = try await makeScan(pageCount: 1)
        await #expect(throws: PDFClient.Error.pageOutOfRange(1)) {
            try await client.edit(source, [.delete(pageIndex: 1)], file("edited"))
        }
    }

    @Test func lockThenUnlockRoundTrips() async throws {
        let source = try await makeScan(pageCount: 1)
        let locked = file("locked")
        try await client.lock(source, PDFClient.Passwords(owner: "owner", user: "user"), locked)
        let lockedProperties = try await client.properties(PDFClient.Source(url: locked))
        #expect(lockedProperties.isLocked)

        let unlocked = file("unlocked")
        try await client.unlock(PDFClient.Source(url: locked, password: "user"), unlocked)
        let unlockedProperties = try await client.properties(PDFClient.Source(url: unlocked))
        #expect(!unlockedProperties.isEncrypted)
        #expect(unlockedProperties.pageCount == 1)
    }

    @Test func lockedSourceWithAWrongPasswordFails() async throws {
        let source = try await makeScan(pageCount: 1)
        let locked = file("locked")
        try await client.lock(source, PDFClient.Passwords(owner: "owner", user: "user"), locked)
        await #expect(throws: PDFClient.Error.wrongPassword) {
            try await client.text(PDFClient.Source(url: locked, password: "nope"))
        }
        await #expect(throws: PDFClient.Error.locked) {
            try await client.text(PDFClient.Source(url: locked))
        }
        await #expect(throws: PDFClient.Error.wrongPassword) {
            try await client.properties(PDFClient.Source(url: locked, password: "nope"))
        }
    }

    @Test func compressKeepsTheTextLayer() async throws {
        let source = try await makeScan(pageCount: 2)
        let compressed = file("compressed")
        try await client.compress(source, .screen, compressed)
        let text = try await client.text(PDFClient.Source(url: compressed))
        #expect(text.count == 2)
        #expect(text[1].contains(Fixture.lineText(onPage: 1)))
    }

    @Test func stampAddsAnAnnotation() async throws {
        let source = try await makeScan(pageCount: 1)
        let stamped = file("stamped")
        let stamp = PDFClient.Stamp(
            pageIndex: 0,
            imageData: Fixture.imageData(),
            bounds: CGRect(x: 10, y: 10, width: 40, height: 20),
            burnsIn: false
        )
        try await client.stamp(source, stamp, stamped)
        let document = try #require(PDFDocument(url: stamped))
        #expect(document.page(at: 0)?.annotations.isEmpty == false)
    }

    @Test func burnedInStampReadsUprightOnAQuarterTurnedPage() async throws {
        let source = try await makeScan(pageCount: 1)
        let turned = file("turned")
        try await client.edit(source, [.rotate(pageIndex: 0, by: .quarter)], turned)
        let mediaBox = try #require(PDFDocument(url: turned)?.page(at: 0)?.bounds(for: .mediaBox))
        let stamped = file("stamped")
        let stamp = PDFClient.Stamp(
            pageIndex: 0,
            imageData: Fixture.topHalfRedImageData(),
            bounds: mediaBox,
            burnsIn: true
        )
        try await client.stamp(PDFClient.Source(url: turned), stamp, stamped)
        let shown = try #require(await Fixture.shownPage(of: stamped))
        #expect(shown.isRed(atHeightFraction: Fixture.upperSample))
        #expect(!shown.isRed(atHeightFraction: Fixture.lowerSample))
    }

    private func file(_ name: String) -> URL {
        folder.appendingPathComponent(name).appendingPathExtension("pdf")
    }

    private func makeScan(
        pageCount: Int,
        name: String = "scan"
    ) async throws -> PDFClient.Source {
        let destination = file(name)
        try await client.make((0..<pageCount).map(Fixture.page), destination)
        return PDFClient.Source(url: destination)
    }
}

@Suite("PDFClient mocks")
struct PDFClientMockTests {
    @Test func happyStreamsMatchesAndThumbnails() async throws {
        let client = PDFClient.happy
        let source = PDFClient.Source(url: URL(fileURLWithPath: "/mock.pdf"))
        let matches = try await collect(client.search(source, PDFClient.Query(text: "Invoice")))
        let request = PDFClient.ThumbnailRequest(maxSize: CGSize(width: 10, height: 10))
        let thumbnails = try await collect(client.thumbnails(source, request))
        #expect(matches.map(\.pageIndex) == [0])
        #expect(thumbnails.map(\.pageIndex) == [0, 1])
    }
}

private func collect<Element>(_ stream: AsyncThrowingStream<Element, Error>) async throws -> [Element] {
    var elements: [Element] = []
    for try await element in stream {
        elements.append(element)
    }
    return elements
}

private enum Fixture {
    static let imageSize = CGSize(width: 200, height: 260)
    static let lineBox = CGRect(x: 0.1, y: 0.1, width: 0.6, height: 0.05)

    static func lineText(onPage pageIndex: Int) -> String {
        "Invoice page \(pageIndex)"
    }

    static func page(_ pageIndex: Int) -> PDFClient.Page {
        PDFClient.Page(
            imageData: imageData(),
            lines: [PDFClient.Line(text: lineText(onPage: pageIndex), boundingBox: lineBox)]
        )
    }

    static func imageData() -> Data {
        UIGraphicsImageRenderer(size: imageSize).jpegData(withCompressionQuality: 1) { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: imageSize))
        }
    }

    // Inside the page's shown area once a landscape page is fitted into the square thumbnail.
    static let upperSample: CGFloat = 0.3
    static let lowerSample: CGFloat = 0.7
    private static let stampSize = CGSize(width: 100, height: 100)
    private static let thumbnailSize = CGSize(width: 200, height: 200)

    static func topHalfRedImageData() -> Data {
        UIGraphicsImageRenderer(size: stampSize).pngData { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: stampSize.width, height: stampSize.height / 2))
        }
    }

    @MainActor
    static func shownPage(of url: URL) -> ShownPixels? {
        guard let document = PDFDocument(url: url), let page = document.page(at: 0) else { return nil }
        return ShownPixels(page.thumbnail(of: thumbnailSize, for: .mediaBox))
    }
}

// The page as shown, read back pixel by pixel down its middle column.
private struct ShownPixels {
    let pixels: [UInt8]
    let width: Int
    let height: Int

    private static let bytesPerPixel = 4
    private static let strongChannel: UInt8 = 200
    private static let weakChannel: UInt8 = 80

    init?(_ image: UIImage) {
        guard let cgImage = image.cgImage else { return nil }
        let imageWidth = cgImage.width
        let imageHeight = cgImage.height
        var bitmap = [UInt8](repeating: 0, count: imageWidth * imageHeight * Self.bytesPerPixel)
        let drawn = bitmap.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress,
                width: imageWidth,
                height: imageHeight,
                bitsPerComponent: 8,
                bytesPerRow: imageWidth * Self.bytesPerPixel,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
            context?.draw(cgImage, in: CGRect(x: 0, y: 0, width: imageWidth, height: imageHeight))
            return context != nil
        }
        guard drawn else { return nil }
        pixels = bitmap
        width = imageWidth
        height = imageHeight
    }

    // The bitmap's first row is the image's top row.
    func isRed(atHeightFraction fraction: CGFloat) -> Bool {
        let offset = (Int(CGFloat(height) * fraction) * width + width / 2) * Self.bytesPerPixel
        let isRedStrong = pixels[offset] > Self.strongChannel
        let areOthersWeak = pixels[offset + 1] < Self.weakChannel && pixels[offset + 2] < Self.weakChannel
        return isRedStrong && areOthersWeak
    }
}
