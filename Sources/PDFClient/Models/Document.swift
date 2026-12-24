import Foundation

extension PDFClient {
    public struct Source: Sendable, Equatable, Hashable {
        public var url: URL
        public var password: String?

        public init(
            url: URL,
            password: String? = nil
        ) {
            self.url = url
            self.password = password
        }
    }

    public struct Properties: Sendable, Equatable {
        public var pageCount: Int
        public var isEncrypted: Bool
        public var isLocked: Bool
        public var title: String?
        public var author: String?

        public init(
            pageCount: Int,
            isEncrypted: Bool,
            isLocked: Bool,
            title: String? = nil,
            author: String? = nil
        ) {
            self.pageCount = pageCount
            self.isEncrypted = isEncrypted
            self.isLocked = isLocked
            self.title = title
            self.author = author
        }
    }

    public struct Passwords: Sendable, Equatable {
        public var owner: String
        public var user: String?

        public init(
            owner: String,
            user: String? = nil
        ) {
            self.owner = owner
            self.user = user
        }
    }

    public struct Quality: Sendable, Equatable, Hashable {
        public var encodesImagesAsJPEG: Bool
        public var downsamplesImagesForScreen: Bool

        public init(
            encodesImagesAsJPEG: Bool,
            downsamplesImagesForScreen: Bool
        ) {
            self.encodesImagesAsJPEG = encodesImagesAsJPEG
            self.downsamplesImagesForScreen = downsamplesImagesForScreen
        }

        public static let jpeg = Quality(encodesImagesAsJPEG: true, downsamplesImagesForScreen: false)
        public static let screen = Quality(encodesImagesAsJPEG: true, downsamplesImagesForScreen: true)
    }

    public enum Error: Swift.Error, Sendable, Equatable, LocalizedError {
        case openFailed(URL)
        case locked
        case wrongPassword
        case noPages
        case pageOutOfRange(Int)
        case unreadableImage
        case writeFailed(URL)

        public var errorDescription: String? {
            switch self {
                case .openFailed(let url): "The PDF at \(url.lastPathComponent) could not be opened."
                case .locked: "The PDF is locked and needs a password."
                case .wrongPassword: "The password does not unlock the PDF."
                case .noPages: "A PDF needs at least one page."
                case .pageOutOfRange(let index): "The PDF has no page \(index + 1)."
                case .unreadableImage: "The image could not be read."
                case .writeFailed(let url): "The PDF could not be written to \(url.lastPathComponent)."
            }
        }
    }
}
