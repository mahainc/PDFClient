import Foundation
import PDFClient
import PDFKit

extension Documents {
    func merge(
        _ sources: [PDFClient.Source],
        into destination: URL
    ) throws {
        let pages = try sources.flatMap { try open($0).copiedPages() }
        try write(pages, to: destination)
    }

    func extract(
        _ pageIndices: [Int],
        from source: PDFClient.Source,
        into destination: URL
    ) throws {
        let document = try open(source)
        let pages = try pageIndices.map { try document.page(checkedAt: $0).copiedPage() }
        try write(pages, to: destination)
    }

    func edit(
        _ source: PDFClient.Source,
        applying operations: [PDFClient.Edit],
        into destination: URL
    ) throws {
        var pages = try open(source).copiedPages()
        for operation in operations {
            try pages.apply(operation)
        }
        try write(pages, to: destination)
    }

    func lock(
        _ source: PDFClient.Source,
        with passwords: PDFClient.Passwords,
        into destination: URL
    ) throws {
        var options: [PDFDocumentWriteOption: Any] = [.ownerPasswordOption: passwords.owner]
        if let user = passwords.user {
            options[.userPasswordOption] = user
        }
        try write(open(source).copiedPages(), to: destination, options: options)
    }

    func unlock(
        _ source: PDFClient.Source,
        into destination: URL
    ) throws {
        try write(open(source).copiedPages(), to: destination)
    }

    func compress(
        _ source: PDFClient.Source,
        to quality: PDFClient.Quality,
        into destination: URL
    ) throws {
        try write(open(source).copiedPages(), to: destination, options: quality.writeOptions)
    }

    func stamp(
        _ stamp: PDFClient.Stamp,
        on source: PDFClient.Source,
        into destination: URL
    ) throws {
        let pages = try open(source).copiedPages()
        guard pages.indices.contains(stamp.pageIndex) else { throw PDFClient.Error.pageOutOfRange(stamp.pageIndex) }
        let image = try UprightImage.decode(stamp.imageData)
        pages[stamp.pageIndex].addAnnotation(ImageStamp(image: image, bounds: stamp.bounds))
        let options: [PDFDocumentWriteOption: Any] = stamp.burnsIn ? [.burnInAnnotationsOption: true] : [:]
        try write(pages, to: destination, options: options)
    }
}

extension PDFDocument {
    func copiedPages() -> [PDFPage] {
        (0..<pageCount).compactMap { page(at: $0)?.copiedPage() }
    }

    func page(checkedAt index: Int) throws -> PDFPage {
        guard let page = page(at: index) else { throw PDFClient.Error.pageOutOfRange(index) }
        return page
    }
}

extension PDFPage {
    func copiedPage() -> PDFPage {
        copy() as? PDFPage ?? self
    }
}

extension [PDFPage] {
    private static let fullTurn = 360

    mutating func apply(_ operation: PDFClient.Edit) throws {
        switch operation {
            case .delete(let pageIndex):
                try checkContains(pageIndex)
                remove(at: pageIndex)
            case .move(let from, let to):
                try checkContains(from)
                try checkContains(to)
                insert(remove(at: from), at: to)
            case .rotate(let pageIndex, let rotation):
                try checkContains(pageIndex)
                self[pageIndex].rotation = (self[pageIndex].rotation + rotation.rawValue) % Self.fullTurn
        }
    }

    private func checkContains(_ index: Int) throws {
        guard indices.contains(index) else { throw PDFClient.Error.pageOutOfRange(index) }
    }
}

extension PDFClient.Quality {
    var writeOptions: [PDFDocumentWriteOption: Any] {
        [
            .saveImagesAsJPEGOption: encodesImagesAsJPEG,
            .optimizeImagesForScreenOption: downsamplesImagesForScreen,
        ]
    }
}
