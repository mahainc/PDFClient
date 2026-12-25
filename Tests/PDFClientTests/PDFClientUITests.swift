import CoreGraphics
import Foundation
import PencilKit
import Testing
import UIKit

@testable import PDFClientUI

@Suite("Shown page")
struct ShownPageTests {
    let mediaBox = CGRect(x: 0, y: 0, width: 600, height: 800)

    @Test func uprightFrameFlipsToPagePoints() {
        let page = ShownPage(mediaBox: mediaBox, rotation: 0)
        let rect = page.pageRect(for: CGRect(x: 0.1, y: 0.2, width: 0.3, height: 0.1))
        #expect(rect.isAlmostEqual(to: CGRect(x: 60, y: 560, width: 180, height: 80)))
    }

    @Test func quarterTurnedPageSwapsItsSizeAndAxes() {
        let page = ShownPage(mediaBox: mediaBox, rotation: 90)
        let rect = page.pageRect(for: CGRect(x: 0, y: 0, width: 0.5, height: 0.25))
        #expect(page.size == CGSize(width: 800, height: 600))
        #expect(rect.isAlmostEqual(to: CGRect(x: 0, y: 0, width: 150, height: 400)))
    }

    @Test func halfTurnedPageMirrorsBothAxes() {
        let page = ShownPage(mediaBox: mediaBox, rotation: 180)
        let rect = page.pageRect(for: CGRect(x: 0, y: 0, width: 0.5, height: 0.25))
        #expect(rect.isAlmostEqual(to: CGRect(x: 300, y: 0, width: 300, height: 200)))
    }

    @Test func negativeRotationCountsAsItsClockwiseTurn() {
        #expect(ShownPage(mediaBox: mediaBox, rotation: -90) == ShownPage(mediaBox: mediaBox, rotation: 270))
    }

    @Test func offsetMediaBoxKeepsItsOrigin() {
        let page = ShownPage(mediaBox: CGRect(x: 20, y: 30, width: 100, height: 100), rotation: 0)
        let rect = page.pageRect(for: CGRect(x: 0, y: 0, width: 1, height: 1))
        #expect(rect.isAlmostEqual(to: CGRect(x: 20, y: 30, width: 100, height: 100)))
    }
}

@Suite("Stamp box")
struct StampBoxTests {
    let box = StampBox(imageSize: CGSize(width: 300, height: 100), pageSize: CGSize(width: 600, height: 800))

    @Test func startsCentredKeepingTheImageShape() {
        let frame = box.frame
        let shownAspect = (frame.width * 600) / (frame.height * 800)
        #expect(abs(frame.midX - 0.5) < 0.0001)
        #expect(abs(frame.midY - 0.5) < 0.0001)
        #expect(abs(frame.width - StampBox.startWidth) < 0.0001)
        #expect(abs(shownAspect - 3) < 0.0001)
    }

    @Test func dragPastTheEdgeStopsAtIt() {
        let frame = box.moved(by: CGSize(width: 2, height: -2)).frame
        #expect(abs(frame.maxX - 1) < 0.0001)
        #expect(abs(frame.minY) < 0.0001)
    }

    @Test func pinchStopsAtThePageWidthAndTheMinimum() {
        #expect(abs(box.scaled(by: 10).frame.width - 1) < 0.0001)
        #expect(abs(box.scaled(by: 0.01).frame.width - StampBox.minimumWidth) < 0.0001)
    }

    @Test func tallImageIsLimitedByThePageHeight() {
        let tall = StampBox(imageSize: CGSize(width: 100, height: 1000), pageSize: CGSize(width: 600, height: 800))
        #expect(abs(tall.scaled(by: 10).frame.height - 1) < 0.0001)
    }
}

@Suite("Signature pad")
@MainActor
struct SignaturePadTests {
    @Test func emptyDrawingHasNoSignature() {
        #expect(PKDrawing().signaturePNG == nil)
    }

    @Test func strokeIsRenderedAsAPNG() throws {
        let points = [CGPoint(x: 10, y: 10), CGPoint(x: 120, y: 40)].enumerated().map { index, location in
            PKStrokePoint(
                location: location,
                timeOffset: TimeInterval(index),
                size: CGSize(width: 4, height: 4),
                opacity: 1,
                force: 1,
                azimuth: 0,
                altitude: .pi / 2
            )
        }
        let stroke = PKStroke(
            ink: PKInk(.pen, color: .black),
            path: PKStrokePath(controlPoints: points, creationDate: Date())
        )
        let signatureData = try #require(PKDrawing(strokes: [stroke]).signaturePNG)
        #expect(UIImage(data: signatureData) != nil)
    }
}

extension CGRect {
    fileprivate func isAlmostEqual(to other: CGRect) -> Bool {
        let tolerance: CGFloat = 0.0001
        return abs(minX - other.minX) < tolerance && abs(minY - other.minY) < tolerance
            && abs(width - other.width) < tolerance && abs(height - other.height) < tolerance
    }
}
