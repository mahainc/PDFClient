import CoreGraphics
import Foundation

extension PDFClient {
    public enum Edit: Sendable, Equatable {
        case delete(pageIndex: Int)
        case move(from: Int, to: Int)
        case rotate(pageIndex: Int, by: Rotation)
    }

    public enum Rotation: Int, Sendable, Equatable {
        case quarter = 90
        case half = 180
        case threeQuarters = 270
    }

    public struct Stamp: Sendable, Equatable {
        public var pageIndex: Int
        public var imageData: Data
        public var bounds: CGRect
        public var burnsIn: Bool

        public init(
            pageIndex: Int,
            imageData: Data,
            bounds: CGRect,
            burnsIn: Bool
        ) {
            self.pageIndex = pageIndex
            self.imageData = imageData
            self.bounds = bounds
            self.burnsIn = burnsIn
        }
    }
}
