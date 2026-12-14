import Foundation
import Testing
@testable import DootCore

@Suite struct AppearanceTests {
    @Test func defaultsToSystemAndReadsWhatWasStored() {
        #expect(Appearance(stored: nil) == .system)
        #expect(Appearance(stored: "sepia") == .system)
        #expect(Appearance(stored: "dark") == .dark)
        #expect(Appearance.allCases.map(\.title) == ["System", "Light", "Dark"])
    }
}

@Suite struct ShortcutMapTests {
    let all = ShortcutMap.groups(capture: "⌥Space").flatMap(\.items)

    @Test func listsTheMenuShortcutsAndTheNewOnes() {
        for keys in ["⌘N", "⌘F", "⌘K", "⌘0", "⌘/", "⌥⌘1", "⌥⌘2", "⌥⌘3", "⇧⌘S", "⌘D", "⇧⌘D", "⇧⌘R", "⌘⌫", "⇧⌘↩", "⌥Space",
                     "⌘7", "⇧⌘M", "⌥⌘⌫", "⇧⌘⌫", "⌘L", "⌘C", "⌥⌘C", "G I", "#", "?"] {
            #expect(all.contains { $0.keys.contains(keys) }, "\(keys)")
        }
    }

    /// The Linear round (DECISIONS 2026-12-14) retired these; ⌘. and ⌘M are never taken.
    @Test func retiredKeysAreGone() {
        for keys in ["⇧⌘K", "⌥⌘K", "⇧⌘I", "⌘.", "⌘M", "P"] {
            #expect(!all.contains { $0.keys.split(separator: " ").contains(Substring(keys)) }, "\(keys)")
        }
        #expect(!all.contains { $0.keys.hasPrefix("P") })
        #expect(!all.contains { $0.keys.split(separator: " ").contains("⌘K") && $0.action.contains("Done") })
    }

    @Test func showsTheCaptureShortcutAsSet() {
        #expect(ShortcutMap.groups(capture: "⌃⌥K")[0].items.map(\.keys) == ["⌃⌥K"])
        #expect(!ShortcutMap.groups(capture: "⌃⌥K").flatMap(\.items).contains { $0.keys.contains("⌥Space") })
        #expect(ShortcutMap.groups(capture: nil)[0].items[0].action.contains("off"))
    }

    @Test func noKeyTwiceInOneGroup() {
        for group in ShortcutMap.groups(capture: "⌥Space") {
            let keys = group.items.map(\.keys)
            #expect(Set(keys).count == keys.count, "\(group.title)")
            #expect(!group.items.isEmpty)
        }
    }
}
