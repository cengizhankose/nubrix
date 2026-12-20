import AppKit
import XCTest
@testable import Nubrix

final class ClipTextRecognizerTests: XCTestCase {
    private func renderPNG(lines: [String]) throws -> Data {
        let size = NSSize(width: 640, height: 80 + 60 * lines.count)
        let rep = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill()
        NSRect(origin: .zero, size: size).fill()
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 36, weight: .medium),
            .foregroundColor: NSColor.black
        ]
        for (index, line) in lines.enumerated() {
            let y = size.height - 80 - CGFloat(index) * 60
            (line as NSString).draw(at: NSPoint(x: 30, y: y), withAttributes: attributes)
        }
        NSGraphicsContext.restoreGraphicsState()
        return try XCTUnwrap(rep.representation(using: .png, properties: [:]))
    }

    func testReadsLinesTopToBottom() throws {
        let png = try renderPNG(lines: ["Invoice number 4821", "Total due 129 dollars"])
        let text = try XCTUnwrap(ClipTextRecognizer.text(in: png))
        XCTAssertEqual(text, "Invoice number 4821\nTotal due 129 dollars")
    }

    func testBlankImageHasNoText() throws {
        let png = try renderPNG(lines: [])
        XCTAssertNil(ClipTextRecognizer.text(in: png))
    }

    func testUnreadableDataHasNoText() {
        XCTAssertNil(ClipTextRecognizer.text(in: Data("not an image".utf8)))
    }
}
