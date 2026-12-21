import Testing
import SwiftUI
import AppKit
import UniformTypeIdentifiers
@testable import ReadMD

// MARK: - Search

@Suite struct SearchTests {
    @Test func caseInsensitiveAllOccurrences() {
        #expect(SearchUtil.ranges(of: "invest", in: "Invest INVEST invest").count == 3)
    }
    @Test func emptyQueryOrText() {
        #expect(SearchUtil.ranges(of: "", in: "abc").isEmpty)
        #expect(SearchUtil.ranges(of: "a", in: "").isEmpty)
    }
    @Test func nonOverlapping() {
        #expect(SearchUtil.ranges(of: "aa", in: "aaaa").count == 2)
    }
    @Test func rangesPointAtMatches() {
        let t = "héllo wörld, WÖRLD"
        let ns = t as NSString
        let r = SearchUtil.ranges(of: "wörld", in: t)
        #expect(r.count == 2)
        #expect(r.map { ns.substring(with: $0).lowercased() } == ["wörld", "wörld"])
    }
    @Test func emojiAndSurrogates() {
        let t = "😀 find 😀 find"
        #expect(SearchUtil.ranges(of: "find", in: t).count == 2)
        #expect(SearchUtil.ranges(of: "😀", in: t).count == 2)
    }
    @Test func regexCharsAreLiteral() {
        #expect(SearchUtil.ranges(of: "(a+)", in: "x (a+) y").count == 1)
        #expect(SearchUtil.ranges(of: ".*", in: "abc").isEmpty)
    }
}

// MARK: - Outline / model

@Suite struct ModelTests {
    let md = "# One\n\ntext\n\n## Two\n\n- a\n- b\n\n### Three\n\n```\ncode\n```\n"

    @Test func headingsAndLevels() {
        let m = DocModel(text: md)
        #expect(m.headings.map(\.title) == ["One", "Two", "Three"])
        #expect(m.headings.map(\.level) == [1, 2, 3])
    }
    @Test func lineRangesCoverBlocks() {
        let m = DocModel(text: md)
        let r = m.lineRanges
        #expect(r.count == m.blocks.count)
        #expect(r[0] == LineRange(start: 1, end: 1))
        // ranges are ordered and non-overlapping
        for i in 1..<r.count { #expect(r[i].start > r[i - 1].end) }
    }
    @Test func blockIndexAtLine() {
        let m = DocModel(text: md)
        #expect(m.blockIndex(atLine: 1) == 0)
        #expect(m.blockIndex(atLine: 5) == 2)           // "## Two"
        #expect(m.blockIndex(atLine: 7) == 3)           // list
        #expect(m.blockIndex(atLine: 4) == nil)         // blank line between blocks
    }
    @Test func emptyDocument() {
        let m = DocModel(text: "")
        #expect(m.blocks.isEmpty && m.headings.isEmpty && m.lineRanges.isEmpty)
    }
    @Test func headingWithInlineMarkupUsesPlainText() {
        let m = DocModel(text: "## A **bold** `code` title\n")
        #expect(m.headings.first?.title == "A bold code title")
    }
}

// MARK: - Scroll mapping (pure math)

@Suite struct ScrollMappingTests {
    func makeSync() -> ScrollSync {
        let s = ScrollSync()
        // 3 blocks: lines 1-2, 4-4, 6-9 ; rendered heights differ from line counts
        s.blockLines = [LineRange(start: 1, end: 2), LineRange(start: 4, end: 4), LineRange(start: 6, end: 9)]
        s.frames = [0: CGRect(x: 0, y: 0, width: 100, height: 100),
                    1: CGRect(x: 0, y: 120, width: 100, height: 40),
                    2: CGRect(x: 0, y: 180, width: 100, height: 400)]
        return s
    }
    @Test func lineToPreview() {
        let s = makeSync()
        #expect(s.previewY(forLine: 1) == 0)
        #expect(s.previewY(forLine: 2) == 50)              // halfway through block 0
        #expect(s.previewY(forLine: 4) == 120)
        #expect(s.previewY(forLine: 6) == 180)
        #expect(s.previewY(forLine: 8) == 380.0)       // 2 of 4 lines in
    }
    @Test func gapLinesSnapToNextBlockTop() {
        let s = makeSync()
        #expect(s.previewY(forLine: 3.5) == 120)           // blank line before block 1
    }
    @Test func previewToLine() {
        let s = makeSync()
        #expect(s.line(forPreviewY: 0) == 1)
        #expect(s.line(forPreviewY: 50) == 2)
        #expect(s.line(forPreviewY: 380) == 8)
    }
    @Test func roundTrip() {
        let s = makeSync()
        for line in stride(from: 1.0, through: 9.5, by: 0.25) {
            guard let y = s.previewY(forLine: line), let back = s.line(forPreviewY: y) else { Issue.record("nil at \(line)"); continue }
            // gaps snap forward; otherwise exact
            #expect(back >= line - 0.0001 && back - line < 1.6)
        }
    }
    @Test func pastEndClampsToLastBlock() {
        let s = makeSync()
        #expect(s.previewY(forLine: 500) != nil)
        #expect(s.line(forPreviewY: 99_999) == 10)
    }
    @Test func emptyStateIsSafe() {
        let s = ScrollSync()
        #expect(s.previewY(forLine: 3) == nil)
        #expect(s.line(forPreviewY: 3) == nil)
    }
}

// MARK: - Documents

@Suite struct DocumentTests {
    @Test func defaultText() { #expect(MarkdownDocument().text.hasPrefix("# Untitled")) }

    @Test func typeIsMarkdown() {
        #expect(UTType.markdownText.conforms(to: .plainText))
        #expect(UTType(filenameExtension: "md")?.conforms(to: .plainText) == true)
    }

    @Test func readsAndWritesRoundTripOnDisk() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("readmd-\(UUID())")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let text = "# Héllo 😀\n\n中文 and العربية\n\n- [ ] task\r\n- done\n"
        let url = dir.appendingPathComponent("a.md")
        try Data(text.utf8).write(to: url)
        let wrapper = try FileWrapper(url: url)
        let back = String(data: wrapper.regularFileContents!, encoding: .utf8)
        #expect(back == text)
    }
}

// MARK: - Top bar layout

@Suite struct LayoutPlanTests {
    @Test func wideShowsEverythingWithSearchField() {
        let p = TopBarLayout.plan(width: 1200, searchForced: false)
        #expect(p.visible == BarItem.allCases && p.hidden.isEmpty && p.searchExpanded)
    }
    @Test func mediumCollapsesSearchFirst() {
        let p = TopBarLayout.plan(width: 650, searchForced: false)
        #expect(p.visible == BarItem.allCases && !p.searchExpanded)
    }
    @Test func narrowOverflowsFromTheRight() {
        let p = TopBarLayout.plan(width: 520, searchForced: false)
        #expect(!p.hidden.isEmpty)
        #expect(p.visible == Array(BarItem.allCases.prefix(p.visible.count)))   // prefix kept
        #expect(!p.searchExpanded)
    }
    @Test func itemsNeverDisappearOrDuplicate() {
        for w in stride(from: 300.0, through: 1600.0, by: 7.0) {
            for forced in [false, true] {
                let p = TopBarLayout.plan(width: CGFloat(w), searchForced: forced)
                #expect((p.visible + p.hidden).sorted { "\($0)" < "\($1)" } == BarItem.allCases.sorted { "\($0)" < "\($1)" })
            }
        }
    }
    @Test func monotonicAsWindowShrinks() {
        var lastVisible = Int.max
        for w in stride(from: 1600.0, through: 400.0, by: -5.0) {
            let n = TopBarLayout.plan(width: CGFloat(w), searchForced: false).visible.count
            #expect(n <= lastVisible)
            lastVisible = n
        }
    }
    @Test func forcedSearchKeepsFieldOpen() {
        #expect(TopBarLayout.plan(width: 560, searchForced: true).searchExpanded)
    }
    @Test func contentFitsAtMinimumWindowWidth() {
        // At the 520pt minimum the bar must still reserve room for the title.
        let p = TopBarLayout.plan(width: 520, searchForced: true)
        let g = Metrics.gap
        let used = Metrics.lead + Metrics.sidebarW + g + Metrics.titleMin + g + Metrics.trailing
            + p.visible.reduce(0) { $0 + $1.width + g } + Metrics.searchWide + g
            + (p.hidden.isEmpty ? 0 : Metrics.pill + g)
        #expect(used <= 520)
    }
}

@Suite struct DecodeTests {
    @Test func utf8() { #expect(MarkdownDocument.decode(Data("héllo".utf8)) == "héllo") }
    @Test func utf8BOMIsStripped() { #expect(MarkdownDocument.decode(Data([0xEF, 0xBB, 0xBF] + Array("hi".utf8))) == "hi") }
    @Test func utf16WithBOM() {
        let d = "héllo".data(using: .utf16)!   // includes BOM
        #expect(MarkdownDocument.decode(d) == "héllo")
    }
    @Test func latin1FallbackOpens() {
        let d = "café".data(using: .isoLatin1)!
        #expect(MarkdownDocument.decode(d) == "café")
    }
    @Test func binaryIsRejected() { #expect(MarkdownDocument.decode(Data([0x89, 0x50, 0x00, 0x47])) == nil) }
    @Test func emptyIsFine() { #expect(MarkdownDocument.decode(Data()) == "") }
    @Test func crlfPreserved() { #expect(MarkdownDocument.decode(Data("a\r\nb".utf8)) == "a\r\nb") }
}

@Suite struct FullScreenLayoutTests {
    @Test func fullScreenFreesRoomForTheTrafficLightGap() {
        // Without traffic lights the bar has more room, so it never shows fewer controls.
        for w in stride(from: 520.0, through: 1000.0, by: 11.0) {
            let a = TopBarLayout.plan(width: CGFloat(w), searchForced: false)
            let b = TopBarLayout.plan(width: CGFloat(w), searchForced: false, fullScreen: true)
            #expect(b.visible.count >= a.visible.count)
        }
    }
}
