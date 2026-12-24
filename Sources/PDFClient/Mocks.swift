import CoreGraphics
import Dependencies
import Foundation

extension PDFClient: TestDependencyKey {
    public static let previewValue = PDFClient.happy
    public static let testValue = PDFClient()
}

extension DependencyValues {
    public var pdf: PDFClient {
        get { self[PDFClient.self] }
        set { self[PDFClient.self] = newValue }
    }
}

extension PDFClient {
    public static let noop = PDFClient(
        make: { _, _ in },
        properties: { _ in Properties(pageCount: 0, isEncrypted: false, isLocked: false) },
        text: { _ in [] },
        search: { _, _ in stream(of: []) },
        thumbnails: { _, _ in stream(of: []) },
        merge: { _, _ in },
        extract: { _, _, _ in },
        edit: { _, _, _ in },
        lock: { _, _, _ in },
        unlock: { _, _ in },
        compress: { _, _, _ in },
        stamp: { _, _, _ in }
    )

    public static let happy: PDFClient = {
        var client = PDFClient.noop
        client.properties = { _ in mockProperties }
        client.text = { _ in mockText }
        client.search = { _, _ in stream(of: mockMatches) }
        client.thumbnails = { _, _ in stream(of: mockThumbnails) }
        return client
    }()

    static let mockProperties = Properties(pageCount: 2, isEncrypted: false, isLocked: false, title: "Invoice 1042")
    static let mockText = ["Invoice 1042\nTotal $48.20", "Thank you"]
    static let mockMatches = [
        Match(pageIndex: 0, text: "Invoice", bounds: CGRect(x: 72, y: 700, width: 80, height: 14))
    ]
    static let mockThumbnails = [
        Thumbnail(pageIndex: 0, imageData: Data()), Thumbnail(pageIndex: 1, imageData: Data()),
    ]

    private static func stream<Element: Sendable>(of elements: [Element]) -> AsyncThrowingStream<Element, Swift.Error> {
        AsyncThrowingStream { continuation in
            elements.forEach { continuation.yield($0) }
            continuation.finish()
        }
    }
}
