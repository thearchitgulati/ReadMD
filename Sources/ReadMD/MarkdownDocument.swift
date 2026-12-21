import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let markdownText = UTType("net.daringfireball.markdown")
        ?? UTType(filenameExtension: "md", conformingTo: .plainText) ?? .plainText
}

struct MarkdownDocument: FileDocument {
    var text: String

    static var readableContentTypes: [UTType] { [.markdownText, .plainText] }
    static var writableContentTypes: [UTType] { [.markdownText] }

    init(text: String = "# Untitled\n\nStart writing **markdown** here.\n") {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        guard let string = Self.decode(data) else { throw CocoaError(.fileReadInapplicableStringEncoding) }
        text = string
    }

    /// UTF-8 first; then UTF-16 (with BOM); then Windows-1252 so legacy files still open
    /// (they are saved back as UTF-8). Binary data (NUL bytes) is rejected.
    static func decode(_ data: Data) -> String? {
        let hasUTF16BOM = data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF])
        if hasUTF16BOM {
            guard let s = String(data: data, encoding: .utf16) else { return nil }
            return s.hasPrefix("\u{FEFF}") ? String(s.dropFirst()) : s
        }
        if data.contains(0) { return nil }
        if var s = String(data: data, encoding: .utf8) {
            if s.hasPrefix("\u{FEFF}") { s.removeFirst() }
            return s
        }
        return String(data: data, encoding: .windowsCP1252) ?? String(data: data, encoding: .isoLatin1)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
