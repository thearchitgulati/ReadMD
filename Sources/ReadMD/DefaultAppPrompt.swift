import AppKit
import UniformTypeIdentifiers
import CoreFoundation

/// Asks the user to make ReadMD the default app for .md files: on first launch,
/// then at one or two random later launches, and never once it is the default
/// (or the user picks "Don't Ask Again").
enum DefaultAppPrompt {
    private static let launchesKey = "launchCount"
    private static let promptsShownKey = "defaultPromptsShown"
    private static let nextPromptKey = "nextPromptLaunch"
    private static let optOutKey = "defaultPromptOptOut"
    private static let acceptedKey = "defaultPromptAccepted"
    static let maxPrompts = 3 // first launch + up to two reminders

    private static var d: UserDefaults { .standard }

    static func launchOccurred() {
        guard Bundle.main.bundleIdentifier != nil, Bundle.main.bundleURL.pathExtension == "app" else { return }
        if shouldPresent(defaults: d, isDefault: isDefault, random: { Int.random(in: $0) }) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { present() }
        }
    }

    /// Counts this launch and decides whether to ask. Pure apart from `defaults`, so it is testable.
    static func shouldPresent(defaults d: UserDefaults, isDefault: Bool,
                              random: (ClosedRange<Int>) -> Int) -> Bool {
        let launches = d.integer(forKey: launchesKey) + 1
        d.set(launches, forKey: launchesKey)

        guard !d.bool(forKey: optOutKey), !isDefault else { return false }
        let shown = d.integer(forKey: promptsShownKey)
        guard shown < maxPrompts else { return false }
        let due = shown == 0 ? 1 : d.integer(forKey: nextPromptKey)
        guard launches >= due else { return false }

        d.set(shown + 1, forKey: promptsShownKey)
        d.set(launches + random(1...2), forKey: nextPromptKey)
        return true
    }

    static func optOut() { d.set(true, forKey: optOutKey) }

    /// Whether ReadMD is already the user's chosen .md app.
    ///
    /// NSWorkspace.urlForApplication(toOpen:) can't be trusted from inside the app: while ReadMD
    /// is running, LaunchServices tends to answer with ReadMD itself even though Finder would
    /// open another app (e.g. Notion). So look for an explicit choice in the LaunchServices
    /// handler list, or a previous "Make Default" from this app.
    private static var isDefault: Bool {
        if d.bool(forKey: acceptedKey) { return true }
        let domain = "com.apple.LaunchServices/com.apple.launchservices.secure" as CFString
        let handlers = CFPreferencesCopyValue("LSHandlers" as CFString, domain,
                                              kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? [[String: Any]] ?? []
        return explicitHandler(in: handlers)?.lowercased() == Bundle.main.bundleIdentifier?.lowercased()
    }

    /// Bundle id the user explicitly chose for Markdown in a LaunchServices handler list.
    static func explicitHandler(in handlers: [[String: Any]]) -> String? {
        for h in handlers {
            let type = (h["LSHandlerContentType"] as? String)?.lowercased()
            let tag = (h["LSHandlerContentTag"] as? String)?.lowercased()
            let tagClass = h["LSHandlerContentTagClass"] as? String
            let isMarkdown = type == "net.daringfireball.markdown"
                || (tagClass == "public.filename-extension" && ["md", "markdown", "mdown"].contains(tag ?? ""))
            guard isMarkdown else { continue }
            return (h["LSHandlerRoleAll"] ?? h["LSHandlerRoleEditor"] ?? h["LSHandlerRoleViewer"]) as? String
        }
        return nil
    }

    private static func present() {
        let alert = NSAlert()
        alert.messageText = "Make ReadMD your default Markdown app?"
        alert.informativeText = "Markdown (.md) files will open in ReadMD when you double-click them in Finder."
        alert.addButton(withTitle: "Make Default")
        alert.addButton(withTitle: "Not Now")
        alert.addButton(withTitle: "Don't Ask Again")
        switch alert.runModal() {
        case .alertFirstButtonReturn:
            NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpen: .markdownText) { error in
                // macOS asks the user to confirm; only remember a success.
                if error == nil { d.set(true, forKey: acceptedKey) }
            }
        case .alertThirdButtonReturn:
            optOut()
        default: break
        }
    }
}
