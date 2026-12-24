import Dependencies
import DependenciesMacros
import Foundation

@DependencyClient
public struct PDFClient: Sendable {
    public var make: @Sendable (_ pages: [Page], _ destination: URL) async throws -> Void
    public var properties: @Sendable (_ source: Source) async throws -> Properties
    public var text: @Sendable (_ source: Source) async throws -> [String]
    public var search: @Sendable (_ source: Source, _ query: Query) -> AsyncThrowingStream<Match, Swift.Error> = {
        _,
        _ in
        AsyncThrowingStream { $0.finish() }
    }
    public var thumbnails:
        @Sendable (_ source: Source, _ request: ThumbnailRequest) -> AsyncThrowingStream<Thumbnail, Swift.Error> = {
            _,
            _ in
            AsyncThrowingStream { $0.finish() }
        }
    public var merge: @Sendable (_ sources: [Source], _ destination: URL) async throws -> Void
    public var extract: @Sendable (_ source: Source, _ pageIndices: [Int], _ destination: URL) async throws -> Void
    public var edit: @Sendable (_ source: Source, _ operations: [Edit], _ destination: URL) async throws -> Void
    public var lock: @Sendable (_ source: Source, _ passwords: Passwords, _ destination: URL) async throws -> Void
    public var unlock: @Sendable (_ source: Source, _ destination: URL) async throws -> Void
    public var compress: @Sendable (_ source: Source, _ quality: Quality, _ destination: URL) async throws -> Void
    public var stamp: @Sendable (_ source: Source, _ stamp: Stamp, _ destination: URL) async throws -> Void
}
