import SwiftUI

enum ViewMode: String, CaseIterable, Identifiable {
    case source = "Source", split = "Split", preview = "Preview"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .source: "chevron.left.forwardslash.chevron.right"
        case .split: "rectangle.split.2x1"
        case .preview: "doc.richtext"
        }
    }
}

// Command Line Tools ship without the SwiftUIMacros plugin, so the `@State` macro
// is unavailable; an ObservableObject + @StateObject works with or without Xcode.
final class ViewState: ObservableObject {
    /// Documents opened from disk start locked (read-only); new documents start editable.
    @Published var isLocked: Bool
    @Published var mode: ViewMode
    @Published var zoom: CGFloat = 1
    @Published var query = ""
    @Published var current = 0
    @Published var scroll: ScrollRequest?
    @Published var showSidebar = false
    @Published var searchOpen = false
    @Published var isFullScreen = false
    @Published var lightsShown = false
    @Published var title = "Untitled"
    @Published var showInfo = false
    @Published var splitFraction: CGFloat = 0.5
    let sync = ScrollSync()

    init(locked: Bool) {
        isLocked = locked
        mode = locked ? .preview : .split
    }

    func requestScroll(_ block: Int) {
        scroll = ScrollRequest(block: block, nonce: (scroll?.nonce ?? 0) + 1)
    }

    func setEditing(_ editing: Bool) {
        isLocked = !editing
        if editing {
            if mode == .preview { mode = .split }   // keep Source/Split if already chosen
        } else {
            mode = .preview
        }
    }
}

struct ContentView: View {
    @Binding var document: MarkdownDocument
    @StateObject private var state: ViewState

    init(document: Binding<MarkdownDocument>, fileURL: URL?) {
        _document = document
        _state = StateObject(wrappedValue: ViewState(locked: fileURL != nil))
    }

    private var matches: [NSRange] { SearchUtil.ranges(of: state.query, in: document.text) }

    var body: some View {
        let model = DocModel(text: document.text)
        let matches = self.matches
        let words = document.text.split { $0.isWhitespace || $0.isNewline }.count

        VStack(spacing: 0) {
            TopBar(
                title: state.title,
                subtitle: subtitle(words: words, matches: matches.count),
                showSidebar: $state.showSidebar,
                query: $state.query,
                searchOpen: $state.searchOpen,
                mode: $state.mode,
                showInfo: $state.showInfo,
                documentText: document.text,
                onZoomOut: { state.zoom = max(0.6, state.zoom - 0.1) },
                onZoomReset: { state.zoom = 1 },
                onZoomIn: { state.zoom = min(2.5, state.zoom + 0.1) },
                onSearchNext: { advance(model, matches) },
                infoContent: { InfoView(text: document.text) },
                isFullScreen: state.isFullScreen,
                lightsShown: state.lightsShown,
                onLightAction: { a in
                    guard let w = NSApp.keyWindow else { return }
                    switch a {
                    case .close: w.performClose(nil)
                    case .exitFullScreen: w.toggleFullScreen(nil)
                    }
                }
            )

            HStack(spacing: 0) {
                if state.showSidebar {
                    Sidebar(headings: model.headings) { state.requestScroll($0) }
                        .frame(width: 230)
                    Divider()
                }
                VStack(spacing: 0) {
                    if state.isLocked { ReadOnlyBanner { withAnimation { state.setEditing(true) } } }
                    content(model)
                }
                .frame(minWidth: 280)
            }
        }
        .frame(minWidth: 520, minHeight: 360)
        .ignoresSafeArea(.container, edges: .top)   // the custom bar owns the top edge
        .background(WindowConfigurator(onTitle: { state.title = $0 }, onFullScreen: { state.isFullScreen = $0; if !$0 { state.lightsShown = false } }, onLights: { state.lightsShown = $0 }))
        .onChange(of: state.query) { _, _ in
            state.current = 0
            jump(model, self.matches)
        }
    }

    @ViewBuilder
    private func content(_ model: DocModel) -> some View {
        switch state.mode {
        case .source:
            editor
        case .preview:
            preview(model)
        case .split:
            // Plain stack (not HSplitView) so both panes share one window-wide toolbar area.
            GeometryReader { geo in
                HStack(spacing: 0) {
                    editor.frame(width: min(max(160, geo.size.width * state.splitFraction),
                                            max(160, geo.size.width - 169)))
                    SplitHandle { x in
                        state.splitFraction = min(0.8, max(0.2, x / max(geo.size.width, 1)))
                    }
                    preview(model).frame(minWidth: 160)
                }
                .coordinateSpace(name: "split")
            }
        }
    }

    private var editor: some View {
        EditorView(text: $document.text, zoom: state.zoom, query: state.query, current: state.current, isEditable: !state.isLocked, sync: state.sync)
    }

    private func preview(_ model: DocModel) -> some View {
        PreviewView(model: model, scale: state.zoom, query: state.query, scroll: state.scroll, sync: state.sync)
    }

    private func subtitle(words: Int, matches: Int) -> String {
        if state.query.isEmpty { return "\(words) word\(words == 1 ? "" : "s")" }
        return matches == 0 ? "No matches" : "\(min(state.current, matches - 1) + 1) of \(matches)"
    }

    private func advance(_ model: DocModel, _ matches: [NSRange]) {
        guard !matches.isEmpty else { return }
        state.current = (state.current + 1) % matches.count
        jump(model, matches)
    }

    /// Scroll the preview to the block that contains the current match.
    private func jump(_ model: DocModel, _ matches: [NSRange]) {
        guard state.current < matches.count else { return }
        let ns = document.text as NSString
        let prefix = ns.substring(to: matches[state.current].location)
        let line = prefix.reduce(1) { $1 == "\n" ? $0 + 1 : $0 }
        if let block = model.blockIndex(atLine: line) { state.requestScroll(block) }
    }
}

struct Sidebar: View {
    let headings: [OutlineItem]
    let onSelect: (Int) -> Void

    var body: some View {
        List {
            if headings.isEmpty {
                Text("No headings").foregroundStyle(.secondary)
            }
            ForEach(headings) { h in
                Button { onSelect(h.id) } label: {
                    Text(h.title)
                        .lineLimit(2)
                        .font(h.level == 1 ? .headline : .body)
                        .padding(.leading, CGFloat(max(0, h.level - 1)) * 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
        }
        .listStyle(.sidebar)
    }
}

struct InfoView: View {
    let text: String

    var body: some View {
        let words = text.split { $0.isWhitespace || $0.isNewline }.count
        let lines = text.isEmpty ? 0 : text.split(separator: "\n", omittingEmptySubsequences: false).count
        let minutes = max(1, Int((Double(words) / 220).rounded(.up)))
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
            GridRow { Text("Words").foregroundStyle(.secondary); Text("\(words)") }
            GridRow { Text("Characters").foregroundStyle(.secondary); Text("\(text.count)") }
            GridRow { Text("Lines").foregroundStyle(.secondary); Text("\(lines)") }
            GridRow { Text("Reading time").foregroundStyle(.secondary); Text("\(minutes) min") }
        }
    }
}

/// Word-style "protected view" bar shown above documents opened read-only.
struct ReadOnlyBanner: View {
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill").foregroundStyle(.secondary)
            Text("This document is open for reading. Do you want to edit it?")
                .font(.callout)
            Spacer()
            Button("Edit", action: onEdit)
                .keyboardShortcut("e", modifiers: .command)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }
}


/// Draggable divider between the editor and the preview.
struct SplitHandle: View {
    let onDrag: (CGFloat) -> Void

    var body: some View {
        Rectangle()
            .fill(Color.clear)
            .frame(width: 9)
            .overlay(Divider())
            .contentShape(Rectangle())
            .pointerStyle(.columnResize)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("split"))
                .onChanged { onDrag($0.location.x) })
    }
}
