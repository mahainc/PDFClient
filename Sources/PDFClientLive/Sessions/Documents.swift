import Foundation
import PDFClient
import PDFKit

actor Documents {
    private let scanWriter = ScanWriter()

    func make(
        _ pages: [PDFClient.Page],
        at destination: URL
    ) throws {
        try scanWriter.write(pages, to: destination)
    }

    func properties(of source: PDFClient.Source) throws -> PDFClient.Properties {
        let document = try load(source.url)
        if let password = source.password, document.isLocked {
            try document.unlockOrThrow(with: password)
        }
        let attributes = document.documentAttributes ?? [:]
        return PDFClient.Properties(
            pageCount: document.isLocked ? 0 : document.pageCount,
            isEncrypted: document.isEncrypted,
            isLocked: document.isLocked,
            title: attributes[PDFDocumentAttribute.titleAttribute] as? String,
            author: attributes[PDFDocumentAttribute.authorAttribute] as? String
        )
    }

    func text(of source: PDFClient.Source) throws -> [String] {
        let document = try open(source)
        return document.copiedPages().map { $0.string ?? "" }
    }

    func open(_ source: PDFClient.Source) throws -> PDFDocument {
        let document = try load(source.url)
        guard document.isLocked else { return document }
        guard let password = source.password else { throw PDFClient.Error.locked }
        try document.unlockOrThrow(with: password)
        return document
    }

    private func load(_ url: URL) throws -> PDFDocument {
        guard let document = PDFDocument(url: url) else { throw PDFClient.Error.openFailed(url) }
        return document
    }

    func write(
        _ pages: [PDFPage],
        to destination: URL,
        options: [PDFDocumentWriteOption: Any] = [:]
    ) throws {
        guard !pages.isEmpty else { throw PDFClient.Error.noPages }
        let document = PDFDocument()
        for (index, page) in pages.enumerated() {
            document.insert(page, at: index)
        }
        guard document.write(to: destination, withOptions: options) else {
            throw PDFClient.Error.writeFailed(destination)
        }
    }
}

extension PDFDocument {
    func unlockOrThrow(with password: String) throws {
        guard unlock(withPassword: password) else { throw PDFClient.Error.wrongPassword }
    }
}
