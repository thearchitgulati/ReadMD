import SwiftUI
import AppKit

enum SearchUtil {
    static func ranges(of query: String, in text: String) -> [NSRange] {
        guard !query.isEmpty else { return [] }
        let ns = text as NSString
        var out: [NSRange] = []
        var r = NSRange(location: 0, length: ns.length)
        while true {
            let f = ns.range(of: query, options: .caseInsensitive, range: r)
            if f.location == NSNotFound { break }
            out.append(f)
            r = NSRange(location: f.upperBound, length: ns.length - f.upperBound)
        }
        return out
    }
}

/// NSTextView-backed plain-text editor (undo, find bar, no smart-quote mangling).
struct EditorView: NSViewRepresentable {
    @Binding var text: String
    var zoom: CGFloat
    var query: String
    var current: Int
    var isEditable = true
    var sync: ScrollSync? = nil

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        let tv = scroll.documentView as! NSTextView
        tv.delegate = context.coordinator
        tv.font = .monospacedSystemFont(ofSize: 13 * zoom, weight: .regular)
        tv.isRichText = false
        tv.allowsUndo = true
        tv.usesFindBar = true
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.textContainerInset = NSSize(width: 24, height: 24)
        tv.drawsBackground = true
        tv.backgroundColor = .textBackgroundColor
        tv.string = text
        sync?.attachEditor(scroll)
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        let tv = scroll.documentView as! NSTextView
        context.coordinator.parent = self
        tv.isEditable = isEditable
        if tv.string != text { tv.string = text; sync?.invalidateLines() }

        let size = 13 * zoom
        if tv.font?.pointSize != size { tv.font = .monospacedSystemFont(ofSize: size, weight: .regular) }

        // Search highlights
        guard let lm = tv.layoutManager else { return }
        let full = NSRange(location: 0, length: (tv.string as NSString).length)
        lm.removeTemporaryAttribute(.backgroundColor, forCharacterRange: full)
        lm.removeTemporaryAttribute(.foregroundColor, forCharacterRange: full)
        let matches = SearchUtil.ranges(of: query, in: tv.string)
        for (i, r) in matches.enumerated() {
            let color = i == current ? NSColor.systemOrange.withAlphaComponent(0.6)
                                     : NSColor.systemYellow.withAlphaComponent(0.45)
            lm.addTemporaryAttribute(.backgroundColor, value: color, forCharacterRange: r)
            lm.addTemporaryAttribute(.foregroundColor, value: NSColor.black, forCharacterRange: r)
        }
        let key = "\(query)|\(current)"
        if key != context.coordinator.lastJump {
            context.coordinator.lastJump = key
            if current < matches.count { tv.scrollRangeToVisible(matches[current]) }
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: EditorView
        var lastJump = ""
        init(_ parent: EditorView) { self.parent = parent }
        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            parent.sync?.invalidateLines()
            parent.text = tv.string
        }
    }
}
