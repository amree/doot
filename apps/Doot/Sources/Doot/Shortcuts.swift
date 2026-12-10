import DootCore
import SwiftUI

/// Help > Keyboard Shortcuts (⌘/, PLAN 8.2): the whole map, read only.
/// Esc or ⌘W closes it.
struct ShortcutsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(ShortcutMap.groups, id: \.title) { group in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(group.title).font(.headline).accessibilityAddTraits(.isHeader)
                        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 5) {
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
                }
            }
            .padding(24)
        }
        .frame(width: 520, height: 600)
        // Esc closes it, like ⌘W (RESEARCH Part 2, 4): nothing in it takes the keys.
        .background {
            Button("Close") { dismiss() }
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .accessibilityHidden(true)
        }
    }
}
