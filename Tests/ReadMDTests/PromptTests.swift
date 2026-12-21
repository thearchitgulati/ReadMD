import Testing
import Foundation
@testable import ReadMD

@Suite struct DefaultPromptTests {
    func freshDefaults() -> UserDefaults {
        let name = "readmd-test-\(UUID())"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }
    /// Simulates N launches and returns the launch numbers on which the prompt appeared.
    func run(launches: Int, isDefault: Bool = false, optOutAfter: Int? = nil, pick: Int = 1, d: UserDefaults) -> [Int] {
        var shown: [Int] = []
        for n in 1...launches {
            if DefaultAppPrompt.shouldPresent(defaults: d, isDefault: isDefault, random: { _ in pick }) { shown.append(n) }
            if n == optOutAfter { d.set(true, forKey: "defaultPromptOptOut") }
        }
        return shown
    }

    @Test func promptsOnFirstLaunch() {
        #expect(run(launches: 1, d: freshDefaults()) == [1])
    }
    @Test func thenRemindsAtMostTwiceMore() {
        #expect(run(launches: 30, d: freshDefaults()).count == DefaultAppPrompt.maxPrompts)
    }
    @Test func reminderGapIsOneOrTwoLaunches() {
        // gap 1 -> launches 1,2,3 ; gap 2 -> launches 1,3,5
        #expect(run(launches: 12, pick: 1, d: freshDefaults()) == [1, 2, 3])
        #expect(run(launches: 12, pick: 2, d: freshDefaults()) == [1, 3, 5])
    }
    @Test func neverAsksWhenAlreadyDefault() {
        #expect(run(launches: 10, isDefault: true, d: freshDefaults()).isEmpty)
    }
    @Test func dontAskAgainIsHonoured() {
        #expect(run(launches: 10, optOutAfter: 1, d: freshDefaults()) == [1])
    }
    @Test func becomingDefaultStopsFurtherPrompts() {
        let d = freshDefaults()
        #expect(DefaultAppPrompt.shouldPresent(defaults: d, isDefault: false, random: { _ in 1 }))
        #expect(!DefaultAppPrompt.shouldPresent(defaults: d, isDefault: true, random: { _ in 1 }))
        #expect(!DefaultAppPrompt.shouldPresent(defaults: d, isDefault: true, random: { _ in 1 }))
    }
    @Test func randomGapStaysInRange() {
        var seen = Set<Int>()
        for _ in 0..<200 {
            let d = freshDefaults()
            _ = DefaultAppPrompt.shouldPresent(defaults: d, isDefault: false, random: { Int.random(in: $0) })
            seen.insert(d.integer(forKey: "nextPromptLaunch") - 1)
        }
        #expect(seen == [1, 2])
    }
}

@Suite struct ExplicitHandlerTests {
    @Test func findsByContentType() {
        let h: [[String: Any]] = [["LSHandlerURLScheme": "http", "LSHandlerRoleAll": "com.apple.safari"],
                                  ["LSHandlerContentType": "net.daringfireball.markdown", "LSHandlerRoleAll": "com.readmd.app"]]
        #expect(DefaultAppPrompt.explicitHandler(in: h) == "com.readmd.app")
    }
    @Test func findsByExtensionTag() {
        let h: [[String: Any]] = [["LSHandlerContentTag": "md", "LSHandlerContentTagClass": "public.filename-extension", "LSHandlerRoleViewer": "notion.id"]]
        #expect(DefaultAppPrompt.explicitHandler(in: h) == "notion.id")
    }
    @Test func nilWhenNoMarkdownEntry() {
        #expect(DefaultAppPrompt.explicitHandler(in: [["LSHandlerContentType": "public.html", "LSHandlerRoleAll": "x"]]) == nil)
        #expect(DefaultAppPrompt.explicitHandler(in: []) == nil)
    }
}
