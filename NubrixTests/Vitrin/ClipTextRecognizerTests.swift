import AppKit
import XCTest
@testable import Nubrix

final class ClipTextRecognizerTests: XCTestCase {
    private func renderPNG(lines: [String]) throws -> Data {
        let size = NSSize(width: 1400, height: 80 + 60 * lines.count)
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

    @MainActor
    private func copied(_ text: String, concealed: Bool) -> (string: String?, types: [NSPasteboard.PasteboardType]) {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.nubrix.tests.\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }
        ClipStore.write(text, concealed: concealed, to: pasteboard)
        return (pasteboard.string(forType: .string), pasteboard.types ?? [])
    }

    @MainActor
    func testCredentialTextIsCopiedConcealed() throws {
        let png = try renderPNG(lines: ["export API_KEY=sk-proj-AbC1dEf2GhI3jKl4MnO5pQr6StU7"])
        let recognized = try XCTUnwrap(ClipStore.recognizedText(in: png))
        XCTAssertTrue(recognized.concealed)
        let result = copied(recognized.text, concealed: recognized.concealed)
        XCTAssertEqual(result.string, recognized.text)
        XCTAssertTrue(result.types.contains(ClipStore.ownPasteboardType))
        XCTAssertTrue(result.types.contains(ClipStore.concealedPasteboardType))
        XCTAssertTrue(ClipboardMonitor.skippedTypes.contains(ClipStore.concealedPasteboardType))
    }

    @MainActor
    func testPlainTextIsCopiedWithoutConcealedMarker() throws {
        let png = try renderPNG(lines: ["Invoice number 4821", "Total due 129 dollars"])
        let recognized = try XCTUnwrap(ClipStore.recognizedText(in: png))
        XCTAssertFalse(recognized.concealed)
        let result = copied(recognized.text, concealed: recognized.concealed)
        XCTAssertEqual(result.string, "Invoice number 4821\nTotal due 129 dollars")
        XCTAssertTrue(result.types.contains(ClipStore.ownPasteboardType))
        XCTAssertFalse(result.types.contains(ClipStore.concealedPasteboardType))
    }
}
