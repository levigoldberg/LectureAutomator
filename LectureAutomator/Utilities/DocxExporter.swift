import Foundation
import AppKit

enum DocxExporter {
    static func export(transcript: String, to folder: URL) throws -> URL {
        let sanitizedTranscript = transcript.replacingOccurrences(of: "\r", with: "")
        let timestamp = DateFormatter.docxFormatter.string(from: Date())
        let fileURL = folder.appendingPathComponent("Lecture_\(timestamp)").appendingPathExtension("docx")

        let attributed = NSAttributedString(
            string: sanitizedTranscript,
            attributes: [
                .font: NSFont.systemFont(ofSize: 13),
                .foregroundColor: NSColor.textColor
            ]
        )

        let documentAttributes: [NSAttributedString.DocumentAttributeKey: Any] = [
            .documentType: NSAttributedString.DocumentType.officeOpenXML,
            .characterEncoding: String.Encoding.utf8.rawValue
        ]

        let fileWrapper = try attributed.fileWrapper(
            from: NSRange(location: 0, length: attributed.length),
            documentAttributes: documentAttributes
        )

        if FileManager.default.fileExists(atPath: fileURL.path) {
            try FileManager.default.removeItem(at: fileURL)
        }

        try fileWrapper.write(to: fileURL, options: .atomic, originalContentsURL: nil)
        return fileURL
    }
}

private extension DateFormatter {
    static let docxFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_'at'_HHmmss"
        return formatter
    }()
}
