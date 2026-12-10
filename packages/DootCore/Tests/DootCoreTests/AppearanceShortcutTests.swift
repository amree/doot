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
    let all = ShortcutMap.groups.flatMap(\.items)

    @Test func listsTheMenuShortcutsAndTheNewOnes() {
        for keys in ["⌘N", "⌘F", "⌘0", "⌘/", "⌥⌘K", "⇧⌘D", "⇧⌘R", "⌘⌫", "⇧⌘↩", "⌥Space"] {
            #expect(all.contains { $0.keys.contains(keys) }, "\(keys)")
        }
    }

    @Test func noKeyTwiceInOneGroup() {
        for group in ShortcutMap.groups {
            let keys = group.items.map(\.keys)
            #expect(Set(keys).count == keys.count, "\(group.title)")
            #expect(!group.items.isEmpty)
        }
    }
}
