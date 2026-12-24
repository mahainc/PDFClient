import CoreGraphics
import Foundation

extension PDFClient {
    public struct Query: Sendable, Equatable {
        public var text: String
        public var limit: Int

        public init(
            text: String,
            limit: Int = Query.defaultLimit
        ) {
            self.text = text
            self.limit = limit
        }

        public static let defaultLimit = 500
    }

    public struct Match: Sendable, Equatable {
        public var pageIndex: Int
        public var text: String
        public var bounds: CGRect

        public init(
            pageIndex: Int,
            text: String,
            bounds: CGRect
        ) {
            self.pageIndex = pageIndex
            self.text = text
            self.bounds = bounds
        }
    }

    public struct ThumbnailRequest: Sendable, Equatable {
        public var pageIndices: [Int]?
        public var maxSize: CGSize

        public init(
            pageIndices: [Int]? = nil,
            maxSize: CGSize
        ) {
            self.pageIndices = pageIndices
            self.maxSize = maxSize
        }
    }

    public struct Thumbnail: Sendable, Equatable {
        public var pageIndex: Int
        public var imageData: Data

        public init(
            pageIndex: Int,
            imageData: Data
        ) {
            self.pageIndex = pageIndex
            self.imageData = imageData
        }
    }
}
