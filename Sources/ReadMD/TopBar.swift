import SwiftUI
import AppKit

// MARK: - Metrics (measured from Preview's toolbar)

enum Metrics {
    static let barHeight: CGFloat = 52
    static let pill: CGFloat = 36            // capsule height
    static let lead: CGFloat = 88            // space reserved for the traffic lights
    static let leadFullScreen: CGFloat = 14  // lights hidden in full screen
    static let gap: CGFloat = 8              // gap between capsules
    static let trailing: CGFloat = 12
    static let titleMin: CGFloat = 96
    static let searchWide: CGFloat = 200
    static let sidebarW: CGFloat = 46
    static let cell: CGFloat = 34            // one icon cell inside a capsule
    static let icon: CGFloat = 17            // symbol point size
}

enum BarItem: CaseIterable {   // left → right; overflow takes from the right
    case zoom, view, info, share

    var width: CGFloat {
        switch self {
        case .zoom: Metrics.cell * 3 + 2 + 16      // three cells, two dividers, padding
        case .view: 58
        case .info, .share: Metrics.pill + 2
        }
    }
}

/// Window-wide top bar modelled on Preview's toolbar: 52pt tall, glass capsules,
/// truncating title, search that collapses to an icon, and a » overflow menu that
/// takes items from the right as the window narrows.
struct TopBar: View {
    let title: String
    let subtitle: String
    @Binding var showSidebar: Bool
    @Binding var query: String
    @Binding var searchOpen: Bool
    @Binding var mode: ViewMode
    @Binding var showInfo: Bool
    let documentText: String
    let onZoomOut: () -> Void
    let onZoomReset: () -> Void
    let onZoomIn: () -> Void
    let onSearchNext: () -> Void
    let infoContent: () -> InfoView
    var isFullScreen = false
    var lightsShown = false

    @FocusState private var searchFocused: Bool

    // MARK: layout plan

    private func plan(width: CGFloat) -> TopBarLayout.Plan {
        TopBarLayout.plan(width: width, searchForced: searchOpen || !query.isEmpty, fullScreen: false)
    }

    // MARK: body

    var body: some View {
        GeometryReader { geo in
            let p = plan(width: geo.size.width)
            GlassEffectContainer(spacing: Metrics.gap) {
                HStack(spacing: Metrics.gap) {
                    Color.clear
                        .frame(width: !isFullScreen ? Metrics.lead : (lightsShown ? Metrics.lead : Metrics.leadFullScreen))
                        .animation(.smooth(duration: 0.25), value: lightsShown)
                        .animation(.smooth(duration: 0.25), value: isFullScreen)

                    capsule(width: Metrics.sidebarW) {
                        iconButton("sidebar.left", help: "Show or hide the outline") {
                            withAnimation(.smooth) { showSidebar.toggle() }
                        }
                        .frame(width: Metrics.sidebarW)
                    }

                    titleBlock

                    ForEach(p.visible, id: \.self) { item in itemView(item) }

                    if !p.hidden.isEmpty { overflow(p.hidden) }

                    searchView(expanded: p.searchExpanded)
                }
                .padding(.trailing, Metrics.trailing)
                .frame(height: Metrics.barHeight)
            }
            .animation(.smooth(duration: 0.2), value: p.visible)
            .animation(.smooth(duration: 0.2), value: p.searchExpanded)
        }
        .frame(height: Metrics.barHeight)
        .background(Color(nsColor: .windowBackgroundColor))
        .background(WindowDragArea())
        .overlay(alignment: .bottom) { Divider() }
        .background { shortcuts }
    }

    // MARK: pieces

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 14, weight: .semibold)).lineLimit(1).truncationMode(.tail)
            Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 6)
        .layoutPriority(0)
    }

    @ViewBuilder
    private func itemView(_ item: BarItem) -> some View {
        switch item {
        case .zoom:
            capsule(width: item.width) {
                HStack(spacing: 0) {
                    iconButton("minus.magnifyingglass", help: "Zoom Out", onZoomOut)
                    divider
                    iconButton("1.magnifyingglass", help: "Actual Size", onZoomReset)
                    divider
                    iconButton("plus.magnifyingglass", help: "Zoom In", onZoomIn)
                }
            }
        case .view:
            capsule(width: item.width) {
                Menu {
                    viewModeItems
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: mode.icon).font(.system(size: Metrics.icon))
                        Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: item.width, height: Metrics.pill)
                    .contentShape(Rectangle())
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .help("Change view")
                .accessibilityLabel("Change view")
            }
        case .info:
            capsule(width: item.width) {
                iconButton("info", help: "Info") { showInfo.toggle() }
                    .popover(isPresented: $showInfo) { infoContent().padding(16) }
            }
        case .share:
            capsule(width: item.width) {
                ShareLink(item: documentText) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: Metrics.icon))
                        .frame(width: Metrics.cell, height: Metrics.pill)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Share")
                .accessibilityLabel("Share")
            }
        }
    }

    private func overflow(_ hidden: [BarItem]) -> some View {
        capsule(width: Metrics.pill + 2) {
            Menu {
                ForEach(hidden, id: \.self) { item in
                    switch item {
                    case .zoom:
                        Button("Zoom Out", systemImage: "minus.magnifyingglass", action: onZoomOut)
                        Button("Actual Size", systemImage: "1.magnifyingglass", action: onZoomReset)
                        Button("Zoom In", systemImage: "plus.magnifyingglass", action: onZoomIn)
                    case .view:
                        viewModeItems
                    case .info:
                        Button("Info", systemImage: "info") { showInfo = true }
                    case .share:
                        ShareLink(item: documentText)
                    }
                }
            } label: {
                Image(systemName: "chevron.right.2").font(.system(size: 15, weight: .medium))
                    .frame(width: Metrics.pill + 2, height: Metrics.pill)
                    .contentShape(Rectangle())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .help("More")
            .accessibilityLabel("More")
            .popover(isPresented: Binding(get: { showInfo && hidden.contains(.info) }, set: { showInfo = $0 })) { infoContent().padding(16) }
        }
    }

    /// A native inline Picker so the menu shows the standard checkmark on the current mode.
    @ViewBuilder
    private var viewModeItems: some View {
        Picker("View", selection: $mode) {
            ForEach(ViewMode.allCases) { m in Text(m.rawValue).tag(m) }
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }

    @ViewBuilder
    private func searchView(expanded: Bool) -> some View {
        if expanded {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search", text: $query)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                    .onSubmit(onSearchNext)
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .frame(width: Metrics.searchWide, height: Metrics.pill)
            .glassEffect(.regular, in: .capsule)
            .onChange(of: searchFocused) { _, focused in
                if !focused && query.isEmpty { searchOpen = false }
            }
        } else {
            capsule(width: Metrics.pill) {
                iconButton("magnifyingglass", help: "Search") {
                    searchOpen = true
                    DispatchQueue.main.async { searchFocused = true }
                }
                .frame(width: Metrics.pill)
            }
        }
    }

    /// Keyboard shortcuts live here so they keep working when a control is in the overflow.
    private var shortcuts: some View {
        Group {
            Button("") { withAnimation(.smooth) { showSidebar.toggle() } }
                .keyboardShortcut("s", modifiers: [.command, .control])
            Button("", action: onZoomOut).keyboardShortcut("-", modifiers: .command)
            Button("", action: onZoomReset).keyboardShortcut("0", modifiers: .command)
            Button("", action: onZoomIn).keyboardShortcut("=", modifiers: .command)
            Button("") { searchOpen = true; DispatchQueue.main.async { searchFocused = true } }
                .keyboardShortcut("f", modifiers: .command)
        }
        .opacity(0).frame(width: 0, height: 0)
    }

    // MARK: helpers

    private var divider: some View {
        Rectangle().fill(Color.secondary.opacity(0.28)).frame(width: 1, height: 20)
    }

    private func iconButton(_ symbol: String, help: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: Metrics.icon))
                .frame(width: Metrics.cell, height: Metrics.pill)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }

    private func capsule<Content: View>(width: CGFloat, @ViewBuilder _ content: () -> Content) -> some View {
        content()
            .frame(width: width, height: Metrics.pill)
            .glassEffect(.regular, in: .capsule)
    }
}

/// Pure layout rules for the bar, kept separate so they can be tested.
enum TopBarLayout {
    struct Plan: Equatable {
        var visible: [BarItem]
        var hidden: [BarItem]
        var searchExpanded: Bool
    }

    static func plan(width: CGFloat, searchForced forced: Bool, fullScreen: Bool = false) -> Plan {
        let g = Metrics.gap
        let base = (fullScreen ? Metrics.leadFullScreen : Metrics.lead) + Metrics.sidebarW + g + Metrics.titleMin + g + Metrics.trailing
        let avail = width - base
        func need(_ items: [BarItem], search: CGFloat, overflow: Bool) -> CGFloat {
            items.reduce(0) { $0 + $1.width + g } + search + g + (overflow ? Metrics.pill + g : 0)
        }
        let all = BarItem.allCases

        if need(all, search: Metrics.searchWide, overflow: false) <= avail {
            return Plan(visible: all, hidden: [], searchExpanded: true)
        }
        if !forced && need(all, search: Metrics.pill, overflow: false) <= avail {
            return Plan(visible: all, hidden: [], searchExpanded: false)
        }
        let sW = forced ? Metrics.searchWide : Metrics.pill
        var vis = all
        while !vis.isEmpty && need(vis, search: sW, overflow: true) > avail { vis.removeLast() }
        return Plan(visible: vis, hidden: all.filter { !vis.contains($0) }, searchExpanded: forced)
    }
}

// MARK: - Window plumbing

/// Lets the bar's empty space drag the window.
struct WindowDragArea: NSViewRepresentable {
    final class V: NSView { override var mouseDownCanMoveWindow: Bool { true } }
    func makeNSView(context: Context) -> NSView { V() }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

/// Hides the system title bar chrome, centers the traffic lights in the 52pt bar,
/// and reports the window's document title.
struct WindowConfigurator: NSViewRepresentable {
    let onTitle: (String) -> Void
    var onFullScreen: (Bool) -> Void = { _ in }
    var onLights: (Bool) -> Void = { _ in }

    final class V: NSView {
        var onTitle: (String) -> Void = { _ in }
        var onFullScreen: (Bool) -> Void = { _ in }
        var onLights: (Bool) -> Void = { _ in }
        var lightsTimer: Timer?
        var lightsShown = false
        var observation: NSKeyValueObservation?
        var observers: [NSObjectProtocol] = []

        deinit { observers.forEach(NotificationCenter.default.removeObserver) }

        override func viewDidMoveToWindow() {
            guard let w = window else { return }
            configure(w)
            let report = onTitle
            DispatchQueue.main.async { report(w.title) }
            observation = w.observe(\.title, options: [.new]) { w, _ in
                DispatchQueue.main.async { report(w.title) }
            }
            // SwiftUI / AppKit re-lay the title bar out on these events.
            let names: [Notification.Name] = [
                NSWindow.didResizeNotification, NSWindow.didEndLiveResizeNotification,
                NSWindow.didBecomeKeyNotification, NSWindow.didChangeScreenNotification,
            ]
            for n in names {
                observers.append(NotificationCenter.default.addObserver(forName: n, object: w, queue: .main) {
                    [weak self, weak w] _ in
                    guard let w else { return }
                    self?.configure(w)
                })
            }
            // Full screen: macOS slides a separate white title pane (with the traffic lights) over the
            // top of the window, which would cover our own bar. Hide that pane so ReadMD's bar is the
            // only top bar; leave with View > Exit Full Screen (or ⌃⌘F).
            let fs: [(Notification.Name, Bool)] = [
                (NSWindow.willEnterFullScreenNotification, true), (NSWindow.didEnterFullScreenNotification, true),
                (NSWindow.willExitFullScreenNotification, false), (NSWindow.didExitFullScreenNotification, false),
            ]
            for (name, entering) in fs {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: w, queue: .main) {
                    [weak self, weak w] _ in
                    guard let self, let w else { return }
                    self.setTitlePaneHidden(w, entering)
                    self.onFullScreen(entering)
                    if !entering { self.configure(w) }
                })
            }
            if w.styleMask.contains(.fullScreen) { setTitlePaneHidden(w, true); onFullScreen(true) }
            for delay in [0.2, 0.6] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self, weak w] in
                    guard let w else { return }
                    self?.configure(w)
                }
            }
        }

        var paneTimer: Timer?

        /// Full screen like Safari: the real system traffic lights stay hidden until the pointer reaches
        /// the top edge. macOS draws them in its own "NSToolbarFullScreenWindow" with a white backing,
        /// which would cover our bar, so strip the backing, make that pane as tall as our bar and centre
        /// the lights in it. Our bar slides right (see `lightsShown`) to make room, as Safari's does.
        func setTitlePaneHidden(_ w: NSWindow, _ fullScreen: Bool) {
            paneTimer?.invalidate(); paneTimer = nil
            lightsTimer?.invalidate(); lightsTimer = nil
            setLights(false)
            guard fullScreen else { return }
            func apply() {
                for win in NSApp.windows where String(describing: type(of: win)) == "NSToolbarFullScreenWindow" {
                    guard let root = win.contentView else { continue }
                    let h = Metrics.barHeight
                    if abs(win.frame.height - h) > 0.5 {
                        var f = win.frame; let top = f.maxY; f.size.height = h; f.origin.y = top - h
                        win.setFrame(f, display: false)
                    }
                    func walk(_ v: NSView) {
                        let n = String(describing: type(of: v))
                        if n == "NSTitlebarBackgroundView" || n == "_NSTitlebarDecorationView" || n == "NSVisualEffectView" { v.isHidden = true; return }
                        if n == "NSTitlebarContainerView" || n == "NSTitlebarView" {
                            if abs(v.frame.height - h) > 0.5 { v.frame.size.height = h; if n == "NSTitlebarContainerView" { v.frame.origin.y = -h } }
                        }
                        if n.hasPrefix("_NSTheme") && n.hasSuffix("Widget") {
                            let y = (h - v.frame.height) / 2
                            // same spacing as the windowed lights: 19, 39, 59 (close, minimise, zoom)
                            let x: CGFloat = n.contains("Close") ? 19 : (n.contains("Zoom") ? 59 : 39)
                            if abs(v.frame.origin.y - y) > 0.5 || abs(v.frame.origin.x - x) > 0.5 { v.frame.origin = CGPoint(x: x, y: y) }
                            return
                        }
                        v.subviews.forEach(walk)
                    }
                    walk(root)
                }
            }
            apply()
            paneTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in apply() }
            // Like Safari, the lights appear when the pointer touches the top of the screen (that includes
            // the menu bar strip above our window, which sends us no mouse events) and go away when it
            // leaves the bar. Poll the pointer position, which needs no permission.
            lightsTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self, weak w] _ in
                guard let self, let w, w.isVisible else { return }
                let below = w.frame.maxY - NSEvent.mouseLocation.y      // >0 = under the window's top edge
                let x = NSEvent.mouseLocation.x
                guard x >= w.frame.minX, x <= w.frame.maxX else { self.setLights(false); return }
                if below <= 8 { self.setLights(true) }
                else if below > Metrics.barHeight + 12 { self.setLights(false) }
            }
        }

        func setLights(_ on: Bool) {
            guard on != lightsShown else { return }
            lightsShown = on
            onLights(on)
        }

        func configure(_ w: NSWindow) {
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.titlebarSeparatorStyle = .none
            w.styleMask.insert(.fullSizeContentView)
            centerTrafficLights(w)
        }

        /// Grow the title bar container to the bar height and center the three buttons in it.
        func centerTrafficLights(_ w: NSWindow) {
            guard !w.styleMask.contains(.fullScreen),
                  let close = w.standardWindowButton(.closeButton),
                  let titlebar = close.superview,
                  let container = titlebar.superview else { return }
            let h: CGFloat = 52
            var cf = container.frame
            cf.size.height = h
            cf.origin.y = w.frame.height - h
            container.frame = cf
            titlebar.frame = container.bounds
            let types: [NSWindow.ButtonType] = [.closeButton, .miniaturizeButton, .zoomButton]
            for (i, t) in types.enumerated() {
                guard let b = w.standardWindowButton(t) else { continue }
                b.setFrameOrigin(NSPoint(x: 19 + CGFloat(i) * 20, y: (h - b.frame.height) / 2))
            }
        }
    }

    func makeNSView(context: Context) -> NSView {
        let v = V()
        v.onTitle = onTitle
        v.onFullScreen = onFullScreen
        v.onLights = onLights
        return v
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
