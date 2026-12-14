import DootCore
import SwiftUI

/// The status popover (the property standard, PLAN 3.5; S and ⇧⌘S): Todo,
/// In progress, Done. 1, 2, 3 pick at once, ↓ ↑ and Return pick, a click
/// picks, Esc closes without a change. It acts on the open card or the
/// selection, one undo step (`ListState.pickStatus`).
struct StatusPopover: View {
    let pick: (Status) -> Void
    let close: () -> Void
    @State private var state: StatusPopoverState
    @FocusState private var focused: Bool

    /// The window's: the open card or the selection.
    init(model: ListModel) {
        self.init(current: model.statusTargets, pick: { model.pickStatus($0) }, close: { model.statusPopoverID = nil })
    }

    /// Any owner: the capture panel's draft too.
    init(current: [Status], pick: @escaping (Status) -> Void, close: @escaping () -> Void) {
        (self.pick, self.close) = (pick, close)
        _state = State(initialValue: StatusPopoverState(current: current))
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(StatusPopoverState.options.enumerated()), id: \.element) { i, status in
                let on = state.highlight == i
                HStack(spacing: 8) {
                    Image(systemName: status.symbol)
                    Text(status.title)
                    Spacer()
                    Text("\(i + 1)").monospacedDigit().foregroundStyle(on ? AnyShapeStyle(.white) : AnyShapeStyle(Color.metadata))
                }
                .foregroundStyle(on ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(RoundedRectangle(cornerRadius: 6).fill(on ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear)))
                .contentShape(Rectangle())
                .onTapGesture { pick(status) }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(status.title), \(i + 1)")
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { pick(status) }
            }
            // The popover's keys (the digits are on each row).
            HStack(spacing: 12) {
                KeyHint(keys: ["↩"], label: "Pick")
                KeyHint(keys: ["Esc"], label: "Close")
            }
            .padding(.horizontal, 10)
            .padding(.top, 6)
            .padding(.bottom, 4)
        }
        .padding(4)
        .frame(width: 200)
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onKeyPress(.downArrow) { state.down(); return .handled }
        .onKeyPress(.upArrow) { state.up(); return .handled }
        .onKeyPress(.return) { pick(state.picked); return .handled }
        .onKeyPress(characters: .decimalDigits) { press in
            guard let status = StatusPopoverState.status(forKey: press.characters) else { return .ignored }
            pick(status)
            return .handled
        }
        .onExitCommand { close() }
        .task {
            await Task.yield()
            focused = true
        }
        .accessibilityLabel("Status")
    }
}
