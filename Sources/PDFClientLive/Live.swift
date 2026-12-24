import ComposableArchitecture
import PDFClient

extension PDFClient: DependencyKey {
    public static var liveValue: PDFClient {
        let documents = Documents()
        return PDFClient(
            make: { pages, destination in try await documents.make(pages, at: destination) },
            properties: { source in try await documents.properties(of: source) },
            text: { source in try await documents.text(of: source) },
            search: { source, query in documents.search(source, for: query) },
            thumbnails: { source, request in documents.thumbnails(of: source, request) },
            merge: { sources, destination in try await documents.merge(sources, into: destination) },
            extract: { source, pageIndices, destination in
                try await documents.extract(pageIndices, from: source, into: destination)
            },
            edit: { source, operations, destination in
                try await documents.edit(source, applying: operations, into: destination)
            },
            lock: { source, passwords, destination in
                try await documents.lock(source, with: passwords, into: destination)
            },
            unlock: { source, destination in try await documents.unlock(source, into: destination) },
            compress: { source, quality, destination in
                try await documents.compress(source, to: quality, into: destination)
            },
            stamp: { source, stamp, destination in try await documents.stamp(stamp, on: source, into: destination) }
        )
    }
}
