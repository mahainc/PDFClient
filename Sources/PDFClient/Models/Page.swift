import CoreGraphics
import Foundation

extension PDFClient {
    public struct Page: Sendable, Equatable {
        public var imageData: Data
        public var lines: [Line]
        public var size: CGSize?

        public init(
            imageData: Data,
            lines: [Line] = [],
            size: CGSize? = nil
        ) {
            self.imageData = imageData
            self.lines = lines
            self.size = size
        }
    }

    public struct Line: Sendable, Equatable {
        public var text: String
        public var boundingBox: CGRect

        public init(
            text: String,
            boundingBox: CGRect
        ) {
            self.text = text
            self.boundingBox = boundingBox
        }
    }
}
