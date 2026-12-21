import SwiftUI

/// The window toolbar, built from real macOS toolbar items so that traffic lights, full screen,
/// the » overflow menu and the collapsing search field behave exactly as in Preview and Safari.
struct ReaderToolbar: ToolbarContent {
    @ObservedObject var state: ViewState
    let documentText: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Button {
                withAnimation(.smooth) { state.showSidebar.toggle() }
            } label: {
                Label("Outline", systemImage: "sidebar.left")
            }
            .keyboardShortcut("s", modifiers: [.control, .command])
            .help("Show or hide the outline")
        }

        ToolbarItemGroup(placement: .primaryAction) {
            Button { state.zoom = max(0.6, state.zoom - 0.1) } label: {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            .keyboardShortcut("-", modifiers: .command)
            .help("Zoom Out")

            Button { state.zoom = 1 } label: {
                Label("Actual Size", systemImage: "1.magnifyingglass")
            }
            .keyboardShortcut("0", modifiers: .command)
            .help("Actual Size")

            Button { state.zoom = min(2.5, state.zoom + 0.1) } label: {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
            .keyboardShortcut("=", modifiers: .command)
            .help("Zoom In")
        }

        ToolbarSpacer(.fixed, placement: .primaryAction)

        ToolbarItem(placement: .primaryAction) {
            Menu {
                // An inline Picker gives the standard checkmark on the current view.
                Picker("View", selection: $state.mode) {
                    ForEach(ViewMode.allCases) { m in Label(m.rawValue, systemImage: m.icon).tag(m) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } label: {
                Label("Change View", systemImage: state.mode.icon)
            }
            .help("Change view")
        }

        ToolbarSpacer(.fixed, placement: .primaryAction)

        ToolbarItem(placement: .primaryAction) {
            Button { state.showInfo.toggle() } label: {
                Label("Info", systemImage: "info")
            }
            .help("Info")
            .popover(isPresented: $state.showInfo) { InfoView(text: documentText).padding(16) }
        }

        ToolbarItem(placement: .primaryAction) {
            ShareLink(item: documentText) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .help("Share")
        }
    }
}
