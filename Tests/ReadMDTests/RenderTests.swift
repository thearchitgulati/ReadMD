import Testing
import SwiftUI
import AppKit
@testable import ReadMD

@MainActor
@Suite struct RenderRobustnessTests {
    func layout(_ md: String, scale: CGFloat = 1, query: String = "") -> NSSize {
        _ = NSApplication.shared
        let sync = ScrollSync()
        let v = NSHostingView(rootView: PreviewView(model: DocModel(text: md), scale: scale, query: query, scroll: nil, sync: sync)
            .frame(width: 700, height: 500))
        v.frame = NSRect(x: 0, y: 0, width: 700, height: 500)
        v.layoutSubtreeIfNeeded()
        return v.fittingSize
    }

    @Test func nastyMarkdownDoesNotCrash() {
        let cases = [
            "",
            "\n\n\n",
            "# ",
            "######## seven hashes",
            "```\nunclosed fence",
            "| a | b |\n|---|\n| 1 |",                          // ragged table
            "| only header |\n|---|",
            "- a\n  - b\n    - c\n      - d\n- [ ] x\n- [x] y",
            "1. one\n1. two\n7. seven",
            "> quote\n> > nested\n> - list in quote",
            "<div>raw *html*</div>\n\ninline <b>html</b> here",
            "![alt](https://example.com/x.png) and [link](https://example.com) and <https://auto.link>",
            "***bold italic*** ~~strike~~ `code` **a *b* c**",
            "Setext\n======\n\nSub\n---",
            "---\n\n***\n\n___",
            "emoji 😀👨‍👩‍👧 rtl مرحبا עברית 中文 \u{0000} control",
            String(repeating: "word ", count: 20_000),
            String(repeating: "# H\n\ntext\n\n", count: 1_500),
            "[ref]: http://x.y\n\n[ref] and [missing]",
            "footnote[^1]\n\n[^1]: note",
            "Term\n: definition",
            "\\*escaped\\* &amp; &lt; entity",
        ]
        for c in cases { _ = layout(c) }
    }

    @Test func zoomAndSearchExtremes() {
        let md = "# T\n\nbody with `code` and **bold** text\n\n| a | b |\n|---|---|\n| 1 | 2 |"
        for s in [0.6, 1.0, 2.5] { _ = layout(md, scale: CGFloat(s)) }
        for q in ["", "t", "body", "`", "*", String(repeating: "x", count: 500), "😀"] { _ = layout(md, query: q) }
    }

    @Test func largeDocumentParsesQuickly() {
        let md = String(repeating: "## Heading\n\nParagraph with **bold** and `code`.\n\n- a\n- b\n\n", count: 5_000)
        let t0 = Date()
        let m = DocModel(text: md)
        _ = m.headings; _ = m.lineRanges
        let dt = Date().timeIntervalSince(t0)
        #expect(m.blocks.count == 15_000)
        #expect(dt < 3.0, "parse+index took \(dt)s")
    }
}

@MainActor
@Suite struct EditorBehaviorTests {
    final class Box: ObservableObject { @Published var text = "hello world\nsecond line" }
    struct Host: View {
        @ObservedObject var box: Box
        var editable: Bool
        var query = ""
        var body: some View {
            EditorView(text: Binding(get: { box.text }, set: { box.text = $0 }), zoom: 1.5, query: query, current: 0, isEditable: editable)
        }
    }
    func textView(_ h: Host) -> NSTextView {
        _ = NSApplication.shared
        let v = NSHostingView(rootView: h.frame(width: 500, height: 300))
        v.frame = NSRect(x: 0, y: 0, width: 500, height: 300)
        let w = NSWindow(contentRect: v.frame, styleMask: [.titled], backing: .buffered, defer: false)
        w.contentView = v
        v.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        func find(_ x: NSView) -> NSTextView? { if let t = x as? NSTextView { return t }; for c in x.subviews { if let f = find(c) { return f } }; return nil }
        return find(v)!
    }
    @Test func lockedEditorIsReadOnlyButSelectable() {
        let tv = textView(Host(box: Box(), editable: false))
        #expect(tv.isEditable == false)
        #expect(tv.isSelectable == true)
    }
    @Test func unlockedEditorEditsFlowBackToBinding() {
        let box = Box()
        let tv = textView(Host(box: box, editable: true))
        #expect(tv.isEditable)
        tv.setSelectedRange(NSRange(location: 0, length: 0))
        tv.insertText("X", replacementRange: NSRange(location: 0, length: 0))
        #expect(box.text.hasPrefix("Xhello"))
    }
    @Test func zoomScalesEditorFont() {
        let tv = textView(Host(box: Box(), editable: true))
        #expect(tv.font?.pointSize == 13 * 1.5)
    }
    @Test func smartSubstitutionsAreOff() {
        let tv = textView(Host(box: Box(), editable: true))
        #expect(!tv.isAutomaticQuoteSubstitutionEnabled && !tv.isAutomaticDashSubstitutionEnabled && !tv.isAutomaticTextReplacementEnabled)
    }
    @Test func searchHighlightsMatches() {
        let tv = textView(Host(box: Box(), editable: true, query: "l"))
        let lm = tv.layoutManager!
        var count = 0
        for loc in 0..<(tv.string as NSString).length {
            if lm.temporaryAttribute(.backgroundColor, atCharacterIndex: loc, effectiveRange: nil) != nil { count += 1 }
        }
        #expect(count == SearchUtil.ranges(of: "l", in: tv.string).count)
    }
}
