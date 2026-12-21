import SwiftUI
import Markdown

// MARK: - Model

struct OutlineItem: Identifiable {
    let id: Int          // top-level block index
    let level: Int
    let title: String
}

struct DocModel {
    let blocks: [Markup]

    init(text: String) {
        blocks = Array(Markdown.Document(parsing: text).children)
    }

    var headings: [OutlineItem] {
        blocks.enumerated().compactMap { i, b in
            guard let h = b as? Markdown.Heading else { return nil }
            return OutlineItem(id: i, level: h.level, title: DocModel.plain(h))
        }
    }

    /// Visible text of a node: like `plainText`, but without the backticks around inline code.
    static func plain(_ m: Markup) -> String {
        switch m {
        case let t as Markdown.Text: return t.string
        case let c as InlineCode: return c.code
        case is SoftBreak, is LineBreak: return " "
        default: return m.children.map(plain).joined()
        }
    }

    var lineRanges: [LineRange] {
        blocks.map { b in
            guard let r = b.range else { return LineRange(start: 0, end: -1) }
            return LineRange(start: r.lowerBound.line, end: r.upperBound.line)
        }
    }

    func blockIndex(atLine line: Int) -> Int? {
        blocks.firstIndex { b in
            guard let r = b.range else { return false }
            return r.lowerBound.line <= line && line <= r.upperBound.line
        }
    }
}

struct ScrollRequest: Equatable {
    var block: Int
    var nonce: Int
}

struct PreviewStyle {
    var scale: CGFloat = 1
    var query: String = ""
}

private struct BlockFramesKey: PreferenceKey {
    static var defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

private struct PreviewStyleKey: EnvironmentKey { static let defaultValue = PreviewStyle() }
extension EnvironmentValues {
    var previewStyle: PreviewStyle {
        get { self[PreviewStyleKey.self] }
        set { self[PreviewStyleKey.self] = newValue }
    }
}

// MARK: - Preview

struct PreviewView: View {
    let model: DocModel
    let scale: CGFloat
    let query: String
    let scroll: ScrollRequest?
    let sync: ScrollSync

    /// Big documents use a lazy stack so opening them stays fast; small ones use an eager
    /// stack so every block reports its frame (needed for exact scroll syncing).
    @ViewBuilder
    private var blockStack: some View {
        if model.blocks.count > 600 {
            LazyVStack(alignment: .leading, spacing: 16 * scale) { blockRows }
        } else {
            VStack(alignment: .leading, spacing: 16 * scale) { blockRows }
        }
    }

    private var blockRows: some View {
        ForEach(Array(model.blocks.enumerated()), id: \.offset) { i, block in
            BlockView(block: block).id(i)
                .background(GeometryReader { g in
                    Color.clear.preference(key: BlockFramesKey.self,
                                           value: [i: g.frame(in: .named("pvcontent"))])
                })
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                blockStack

                .frame(maxWidth: 820, alignment: .leading)
                .padding(.horizontal, 44)
                .padding(.vertical, 40)
                .frame(maxWidth: .infinity)
                .textSelection(.enabled)
                .coordinateSpace(name: "pvcontent")
                .background(ScrollFinder { sync.attachPreview($0) })
                .onPreferenceChange(BlockFramesKey.self) { sync.frames = $0 }
            }
            .scrollEdgeEffectHidden(true, for: .top)   // no per-pane bar; the window toolbar is the only one
            .onChange(of: model.lineRanges, initial: true) { _, new in sync.blockLines = new }
            .onChange(of: scroll) { _, new in
                guard let new else { return }
                withAnimation(.smooth) { proxy.scrollTo(new.block, anchor: .top) }
            }
        }
        .environment(\.previewStyle, PreviewStyle(scale: scale, query: query))
        .background(Color(nsColor: .textBackgroundColor))
    }
}

private struct BlockList: View {
    let blocks: [Markup]
    @Environment(\.previewStyle) private var style
    var body: some View {
        VStack(alignment: .leading, spacing: 12 * style.scale) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                BlockView(block: block)
            }
        }
    }
}

private struct BlockView: View {
    let block: Markup
    @Environment(\.previewStyle) private var style

    private var s: CGFloat { style.scale }

    var body: some View {
        switch block {
        case let h as Heading:
            SwiftUI.Text(inline(h, style.query))
                .font(.system(size: headingSize(h.level) * s, weight: h.level <= 2 ? .bold : .semibold))
                .padding(.top, h.level == 1 ? 0 : 10 * s)
        case let p as Paragraph:
            SwiftUI.Text(inline(p, style.query))
                .font(.system(size: 16 * s))
                .lineSpacing(5 * s)
        case let c as CodeBlock:
            SwiftUI.Text(c.code.trimmingCharacters(in: .newlines))
                .font(.system(size: 14 * s, design: .monospaced))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
        case let q as BlockQuote:
            HStack(alignment: .top, spacing: 12) {
                Rectangle().fill(Color.secondary.opacity(0.4)).frame(width: 3)
                BlockList(blocks: Array(q.children)).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        case let l as UnorderedList:
            VStack(alignment: .leading, spacing: 6 * s) {
                ForEach(Array(l.listItems.enumerated()), id: \.offset) { _, item in
                    ItemView(item: item, marker: nil)
                }
            }
        case let l as OrderedList:
            VStack(alignment: .leading, spacing: 6 * s) {
                ForEach(Array(l.listItems.enumerated()), id: \.offset) { i, item in
                    ItemView(item: item, marker: "\(Int(l.startIndex) + i).")
                }
            }
        case is ThematicBreak:
            Divider().padding(.vertical, 6)
        case let t as Markdown.Table:
            TableBlock(table: t)
        case let h as HTMLBlock:
            SwiftUI.Text(h.rawHTML).font(.system(size: 14 * s, design: .monospaced)).foregroundStyle(.secondary)
        default:
            SwiftUI.Text(block.format())
        }
    }

    private func headingSize(_ level: Int) -> CGFloat {
        switch level {
        case 1: 36
        case 2: 27
        case 3: 21
        default: 17
        }
    }
}

private struct ItemView: View {
    let item: ListItem
    let marker: String?
    @Environment(\.previewStyle) private var style

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let checkbox = item.checkbox {
                Image(systemName: checkbox == .checked ? "checkmark.square.fill" : "square")
                    .foregroundStyle(checkbox == .checked ? Color.accentColor : .secondary)
            } else {
                SwiftUI.Text(marker ?? "•")
                    .font(.system(size: 16 * style.scale))
                    .foregroundStyle(.secondary)
            }
            BlockList(blocks: Array(item.children))
        }
    }
}

private struct TableBlock: View {
    let table: Markdown.Table
    @Environment(\.previewStyle) private var style

    var body: some View {
        let s = style.scale
        Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
            GridRow {
                ForEach(Array(table.head.cells.enumerated()), id: \.offset) { _, c in
                    SwiftUI.Text(inline(c, style.query))
                        .font(.system(size: 15 * s, weight: .semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.12))
                }
            }
            ForEach(Array(table.body.rows.enumerated()), id: \.offset) { _, row in
                Divider().gridCellColumns(max(table.head.childCount, 1))
                GridRow {
                    ForEach(Array(row.cells.enumerated()), id: \.offset) { _, c in
                        SwiftUI.Text(inline(c, style.query))
                            .font(.system(size: 15 * s))
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
    }
}

// MARK: - Inline rendering

private func inline(_ markup: Markup, _ q: String) -> AttributedString {
    var result = AttributedString()
    for child in markup.children { result += inlineNode(child, q) }
    return result
}

private func styled(_ markup: Markup, _ q: String, _ intent: InlinePresentationIntent) -> AttributedString {
    var s = inline(markup, q)
    let copy = s
    for run in copy.runs {
        s[run.range].inlinePresentationIntent = (run.inlinePresentationIntent ?? []).union(intent)
    }
    return s
}

private func highlight(_ s: AttributedString, _ q: String) -> AttributedString {
    guard !q.isEmpty else { return s }
    var out = s
    let plain = String(out.characters)
    var from = plain.startIndex
    while let r = plain.range(of: q, options: .caseInsensitive, range: from..<plain.endIndex) {
        let lo = out.index(out.startIndex, offsetByCharacters: plain.distance(from: plain.startIndex, to: r.lowerBound))
        let hi = out.index(lo, offsetByCharacters: plain.distance(from: r.lowerBound, to: r.upperBound))
        out[lo..<hi].backgroundColor = Color.yellow.opacity(0.7)
        out[lo..<hi].foregroundColor = .black     // readable in dark mode too
        from = r.upperBound
    }
    return out
}

private func inlineNode(_ node: Markup, _ q: String) -> AttributedString {
    switch node {
    case let t as Markdown.Text: return highlight(AttributedString(t.string), q)
    case let s as Strong: return styled(s, q, .stronglyEmphasized)
    case let e as Emphasis: return styled(e, q, .emphasized)
    case let s as Strikethrough: return styled(s, q, .strikethrough)
    case let c as InlineCode:
        var s = AttributedString(c.code)
        s.font = .system(.body, design: .monospaced)
        s.backgroundColor = Color.secondary.opacity(0.15)
        return highlight(s, q)
    case let l as Markdown.Link:
        var s = inline(l, q)
        if let d = l.destination, let url = URL(string: d) { s.link = url }
        return s
    case let i as Markdown.Image:
        return AttributedString("[image: \(i.plainText)]")
    case is SoftBreak: return AttributedString(" ")
    case is LineBreak: return AttributedString("\n")
    case let h as InlineHTML: return AttributedString(h.rawHTML)
    default: return inline(node, q)
    }
}
