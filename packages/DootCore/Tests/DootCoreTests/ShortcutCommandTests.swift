import Foundation
import Testing
@testable import DootCore

/// User request 2026-12-15: ShortcutMap is the one source of every key shown.
@Suite struct ShortcutCommandTests {
    @Test func everyCommandHasItsRow() {
        for c in ShortcutMap.Command.allCases {
            #expect(!ShortcutMap.keys(c).isEmpty, "\(c)")
        }
    }

    @Test func everyContextMenuCommandHasAKey() {
        for deleted in [false, true] {
            for c in ShortcutMap.contextCommands(inRecentlyDeleted: deleted) {
                #expect(ShortcutMap.primary(c) != nil, "\(c)")
            }
        }
    }

    @Test func primaryIsTheFirst() {
        #expect(ShortcutMap.primary(.setDate) == "D")
        #expect(ShortcutMap.primary(.status) == "S")
        #expect(ShortcutMap.primary(.editLink) == "⌘L")
        #expect(ShortcutMap.primary(.toggleDone) == "Space")
        #expect(ShortcutMap.primary(.recover) == "⌘⌫")
        #expect(ShortcutMap.keys(.setDate) == ["D", "⇧D", "⌘D"])
    }

    @Test func keysByPlace() {
        #expect(ShortcutMap.keys(.setDate, in: .field) == ["⌘D"])
        #expect(ShortcutMap.keys(.status, in: .field) == ["⇧⌘S"])
        #expect(ShortcutMap.keys(.editLink, in: .field) == ["⌘L", "⌃L"])
        #expect(ShortcutMap.keys(.editLink, in: .panel) == ["⌃L"])
        #expect(ShortcutMap.keys(.setDate, in: .panel).isEmpty)
        #expect(ShortcutMap.keys(.setDate, in: .list) == ["D", "⇧D", "⌘D"])
    }

    @Test func chords() {
        typealias C = ShortcutMap.Chord
        let d = C("D")
        #expect(d.key == "d" && !d.command && !d.shift && !d.option && !d.control)
        #expect(C("⇧D").shift && C("⇧D").key == "d")
        #expect(C("⇧⌘S").command && C("⇧⌘S").shift && C("⇧⌘S").key == "s")
        #expect(C("⌥⌘↑").key == "up" && C("⌥⌘↑").option)
        #expect(C("Space").key == "space")
        #expect(C("⌫").key == "delete")
        #expect(C("⌘⌫").key == "delete" && C("⌘⌫").command)
        #expect(C("#").key == "#")
        #expect(C("⌃L").control && C("⌃L").key == "l")
        #expect(C("⌥⌘1").key == "1")
    }

    /// Context menus show the main menu's chord, never a bare list key.
    @Test func contextMenuKeysAreChords() {
        for deleted in [false, true] {
            for c in ShortcutMap.contextCommands(inRecentlyDeleted: deleted) {
                let key = ShortcutMap.menuKey(c)
                #expect(key != nil, "\(c)")
                let chord = ShortcutMap.Chord(key ?? "")
                #expect(chord.command || chord.option || chord.control, "\(c)")
            }
        }
        #expect(ShortcutMap.menuKey(.toggleDone) == "⌥⌘3")
        #expect(ShortcutMap.menuKey(.setDate) == "⌘D")
        #expect(ShortcutMap.menuKey(.planToday) == "⌘T")
        #expect(ShortcutMap.menuKey(.delete) == "⌘⌫")
        #expect(ShortcutMap.menuKey(.deleteImmediately) == "⌥⌘⌫")
    }
}
