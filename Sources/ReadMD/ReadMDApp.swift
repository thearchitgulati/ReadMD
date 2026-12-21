import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        // Like Pages, Keynote and Preview: closing an edited document asks whether to keep the changes,
        // instead of silently saving them into the file.
        UserDefaults.standard.set(true, forKey: "NSCloseAlwaysConfirmsChanges")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Needed when running as a bare SwiftPM executable (no .app bundle).
        NSApp.setActivationPolicy(.regular)
        // Use the bundled icon explicitly so the Dock and About panel never show a placeholder.
        if let icon = Bundle.main.image(forResource: "AppIcon") { NSApp.applicationIconImage = icon }
        NSApp.activate(ignoringOtherApps: true)
        DefaultAppPrompt.launchOccurred()
    }
}

@main
struct ReadMDApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        DocumentGroup(newDocument: MarkdownDocument()) { file in
            ContentView(document: file.$document, fileURL: file.fileURL)
        }
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About ReadMD") { AboutPanel.show() }
            }
        }
        .windowToolbarStyle(.unified)
    }
}


/// Standard macOS About panel (icon, name, version, copyright) plus a short credits note.
enum AboutPanel {
    static func show() {
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        let font = NSFont.systemFont(ofSize: 11)
        let credits = NSMutableAttributedString(
            string: "A simple, native Markdown reader and editor.\n\nMarkdown parsing by swift-markdown\n(Apache License 2.0).\n\nCopyright © 2026 Archit Gulati. All rights reserved.",
            attributes: [.font: font, .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: para])
        // The copyright is part of the credits so it shares their style; the panel's own
        // copyright line (normally read from Info.plist) is blanked to avoid a duplicate.
        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: credits,
            NSApplication.AboutPanelOptionKey(rawValue: "Copyright"): "",
        ])
        NSApp.activate(ignoringOtherApps: true)
    }
}
