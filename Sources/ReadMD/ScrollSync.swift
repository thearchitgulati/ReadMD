import AppKit
import SwiftUI

struct LineRange: Equatable {
    var start: Int   // 1-based, inclusive
    var end: Int     // inclusive
}

/// Keeps the source editor and the rendered preview scrolled to the same place.
///
/// Both panes are AppKit scroll views underneath. Positions are translated through
/// markdown source lines: editor offset -> (fractional) source line -> preview block
/// frame -> preview offset, and back. Programmatic scrolls are flagged so they don't
/// echo back and forth.
final class ScrollSync {
    weak var editor: NSScrollView?
    weak var preview: NSScrollView?
    var frames: [Int: CGRect] = [:]          // preview block frames, in content coordinates
    var blockLines: [LineRange] = []         // source lines per top-level block

    private var programmatic = false
    private var editorToken: NSObjectProtocol?
    private var previewToken: NSObjectProtocol?
    private var lineStarts: [Int]?

    func invalidateLines() { lineStarts = nil }

    // MARK: attach

    func attachEditor(_ sv: NSScrollView) {
        guard editor !== sv else { return }
        if let t = editorToken { NotificationCenter.default.removeObserver(t) }
        editor = sv
        sv.contentView.postsBoundsChangedNotifications = true
        editorToken = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification, object: sv.contentView, queue: .main
        ) { [weak self] _ in self?.editorScrolled() }
    }

    func attachPreview(_ sv: NSScrollView) {
        guard preview !== sv else { return }
        if let t = previewToken { NotificationCenter.default.removeObserver(t) }
        preview = sv
        sv.contentView.postsBoundsChangedNotifications = true
        previewToken = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification, object: sv.contentView, queue: .main
        ) { [weak self] _ in self?.previewScrolled() }
    }

    // MARK: events

    /// Fallback if a pane's scroll view was never registered: look for it in the window.
    private func discover(from sv: NSScrollView) {
        guard let root = sv.window?.contentView else { return }
        func walk(_ v: NSView) {
            if let s = v as? NSScrollView, s !== sv {
                if s.documentView is NSTextView { if editor == nil || editor?.window == nil { attachEditor(s) } }
                else if preview == nil || preview?.window == nil { attachPreview(s) }
            }
            v.subviews.forEach(walk)
        }
        walk(root)
    }

    func editorScrolled() {
        if let ed = editor, preview == nil || preview?.window == nil { discover(from: ed) }
        guard !programmatic, let ed = live(editor), live(preview) != nil,
              let line = editorLine(ed), let y = previewY(forLine: line) else { return }
        setPreview(contentY: y)
    }

    func previewScrolled() {
        if let pv = preview, editor == nil || editor?.window == nil { discover(from: pv) }
        guard !programmatic, let pv = live(preview), live(editor) != nil else { return }
        let y = pv.contentView.bounds.origin.y + pv.contentInsets.top
        guard let line = line(forPreviewY: y), let off = editorOffset(forLine: line) else { return }
        setEditor(offsetY: off)
    }

    private func live(_ sv: NSScrollView?) -> NSScrollView? {
        guard let sv, sv.window != nil else { return nil }
        return sv
    }

    // MARK: preview side (block frames)

    func previewY(forLine L: Double) -> CGFloat? {
        guard !blockLines.isEmpty else { return nil }
        var idx = blockLines.indices.last!
        for (i, b) in blockLines.enumerated() where L < Double(b.end + 1) { idx = i; break }
        guard let f = frames[idx] else { return nil }
        let b = blockLines[idx]
        let span = Double(max(1, b.end + 1 - b.start))
        let frac = max(0, min(1, (L - Double(b.start)) / span))
        return f.minY + CGFloat(frac) * f.height
    }

    func line(forPreviewY y: CGFloat) -> Double? {
        guard !blockLines.isEmpty, !frames.isEmpty else { return nil }
        for i in frames.keys.sorted() where i < blockLines.count {
            guard let f = frames[i] else { continue }
            if y < f.maxY {
                let b = blockLines[i]
                let frac = max(0, min(1, Double((y - f.minY) / max(f.height, 1))))
                return Double(b.start) + frac * Double(max(1, b.end + 1 - b.start))
            }
        }
        return Double(blockLines.last!.end + 1)
    }

    private func setPreview(contentY: CGFloat) {
        guard let sv = preview, let doc = sv.documentView else { return }
        let top = sv.contentInsets.top
        let maxY = max(-top, doc.bounds.height - sv.contentView.bounds.height + sv.contentInsets.bottom)
        let y = min(max(contentY - top, -top), maxY)
        scroll(sv, toY: y)
    }

    // MARK: editor side (text layout)

    private func textParts(_ sv: NSScrollView) -> (NSTextView, NSLayoutManager, NSTextContainer)? {
        guard let tv = sv.documentView as? NSTextView, let lm = tv.layoutManager,
              let tc = tv.textContainer else { return nil }
        return (tv, lm, tc)
    }

    private func starts(_ tv: NSTextView) -> [Int] {
        if let s = lineStarts { return s }
        var s = [0]
        let ns = tv.string as NSString
        var i = 0
        while i < ns.length {
            let r = ns.lineRange(for: NSRange(location: i, length: 0))
            i = r.upperBound
            if i < ns.length { s.append(i) }
        }
        lineStarts = s
        return s
    }

    private func lineBox(_ lm: NSLayoutManager, _ tc: NSTextContainer, _ ns: NSString, at loc: Int) -> CGRect {
        let lr = ns.lineRange(for: NSRange(location: min(loc, max(0, ns.length - 1)), length: 0))
        let g = lm.glyphRange(forCharacterRange: lr, actualCharacterRange: nil)
        return lm.boundingRect(forGlyphRange: g, in: tc)
    }

    func editorLine(_ sv: NSScrollView) -> Double? {
        guard let (tv, lm, tc) = textParts(sv), tv.string.utf16.count > 0 else { return 1 }
        let y = sv.contentView.bounds.origin.y + sv.contentInsets.top - tv.textContainerOrigin.y
        let glyph = lm.glyphIndex(for: NSPoint(x: 0, y: max(0, y)), in: tc)
        let ch = lm.characterIndexForGlyph(at: glyph)
        let s = starts(tv)
        // binary search: last line start <= ch
        var lo = 0, hi = s.count - 1
        while lo < hi {
            let mid = (lo + hi + 1) / 2
            if s[mid] <= ch { lo = mid } else { hi = mid - 1 }
        }
        let box = lineBox(lm, tc, tv.string as NSString, at: s[lo])
        let frac = max(0, min(1, Double((y - box.minY) / max(box.height, 1))))
        return Double(lo + 1) + frac
    }

    func editorOffset(forLine L: Double) -> CGFloat? {
        guard let sv = live(editor), let (tv, lm, tc) = textParts(sv), tv.string.utf16.count > 0 else { return nil }
        if L <= 1.0 { return -sv.contentInsets.top }   // top of document incl. padding
        let s = starts(tv)
        let n = max(1, min(s.count, Int(floor(L))))
        let frac = n == Int(floor(L)) ? L - floor(L) : 0
        let box = lineBox(lm, tc, tv.string as NSString, at: s[n - 1])
        return box.minY + CGFloat(frac) * box.height + tv.textContainerOrigin.y - sv.contentInsets.top
    }

    private func setEditor(offsetY: CGFloat) {
        guard let sv = editor, let doc = sv.documentView else { return }
        let top = sv.contentInsets.top
        let maxY = max(-top, doc.bounds.height - sv.contentView.bounds.height + sv.contentInsets.bottom)
        scroll(sv, toY: min(max(offsetY, -top), maxY))
    }

    private func scroll(_ sv: NSScrollView, toY y: CGFloat) {
        if abs(sv.contentView.bounds.origin.y - y) < 0.5 { return }
        programmatic = true
        sv.contentView.scroll(to: NSPoint(x: sv.contentView.bounds.origin.x, y: y))
        sv.reflectScrolledClipView(sv.contentView)
        programmatic = false
    }
}

/// Finds the NSScrollView that hosts a SwiftUI ScrollView so it can be driven directly.
/// The view is not yet in the hierarchy when it is created, so it retries until the
/// scroll view is reachable (and again whenever it moves to a new window or superview).
struct ScrollFinder: NSViewRepresentable {
    let onFind: (NSScrollView) -> Void

    final class V: NSView {
        var onFind: (NSScrollView) -> Void = { _ in }

        override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); find(0) }
        override func viewDidMoveToSuperview() { super.viewDidMoveToSuperview(); find(0) }

        func find(_ attempt: Int) {
            if let sv = enclosingScrollView {
                onFind(sv)
            } else if attempt < 30 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.find(attempt + 1) }
            }
        }
    }

    func makeNSView(context: Context) -> V {
        let v = V()
        v.onFind = onFind
        return v
    }

    func updateNSView(_ v: V, context: Context) {
        v.onFind = onFind
        v.find(0)
    }
}
