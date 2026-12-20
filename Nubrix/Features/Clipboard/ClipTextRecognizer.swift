import Foundation
import Vision

/// Reads the text in a clipboard image with Vision, on device.
enum ClipTextRecognizer {
    /// Returns the recognized lines joined by newlines, or nil when the image has no text.
    /// Blocks while Vision runs; call it off the main thread.
    static func text(in imageData: Data) -> String? {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        let handler = VNImageRequestHandler(data: imageData)
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
