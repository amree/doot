import DootCore
import KeyboardShortcuts
import SwiftUI

/// Help > Keyboard Shortcuts (⌘/, PLAN 8.2): the whole map, read only.
/// Esc or ⌘W closes it.
struct ShortcutsView: View {
    @Environment(\.dismiss) private var dismiss
    /// Read each time the window opens, so a newly recorded shortcut shows.
    @State private var capture = Self.storedCapture
    private static var storedCapture: String? { KeyboardShortcuts.getShortcut(for: .capture).map { "\($0)" } }

    var body: some View {
        ScrollView {
            // One grid: group headers sit in the description column, so headers,
            // descriptions and the right-aligned keys line up (user feedback 2026-12-10).
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 5) {
                ForEach(Array(ShortcutMap.groups(capture: capture).enumerated()), id: \.element.title) { index, group in
                    GridRow {
                        Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                        // 16 pt above a header (none above the first), 8 pt below it,
                        // with the grid's 5 pt row spacing.
                        Text(group.title).font(.headline).accessibilityAddTraits(.isHeader)
                            .padding(.top, index == 0 ? 0 : 11)
                            .padding(.bottom, 3)
                    }
                    ForEach(group.items, id: \.self) { item in
                        GridRow {
                            Text(item.keys)
                                .font(.body.weight(.medium))
                                .monospacedDigit()
                                .frame(width: 150, alignment: .trailing)
                            Text(item.action).foregroundStyle(Color.metadata)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .padding(24)
        }
        .frame(width: 520, height: 600)
        .onAppear { capture = Self.storedCapture }
        // Esc closes it, like ⌘W (RESEARCH Part 2, 4): nothing in it takes the keys.
        .background {
            Button("Close") { dismiss() }
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .accessibilityHidden(true)
        }
    }
}
