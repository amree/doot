import DootCore
import SwiftData
import SwiftUI

struct MainView: View {
    @Bindable var model: ListModel
    @Query private var items: [TodoItem]
    @Environment(\.undoManager) private var undoManager
    @FocusState private var focus: Focus?
    // One view until M2 adds the rest of the sidebar.
    @State private var sidebar: String? = "Inbox"

    enum Focus: Hashable { case list, title(UUID) }

    /// 28 pt rows with no padding above or below (PLAN 8.5).
    private let rowInsets = EdgeInsets(top: 0, leading: 2, bottom: 0, trailing: 8)

    private var menuState: MenuState {
        MenuState(selected: model.selection.count, editing: model.editingID != nil, allDone: model.selectionIsAllDone)
    }

    var body: some View {
        let rows = model.rows(from: items)
        NavigationSplitView {
            List(selection: $sidebar) {
                Label("Inbox", systemImage: "tray")
                    .badge(rows.filter { $0.status != .done }.count)
                    .tag("Inbox")
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            taskList(rows)
                .navigationTitle("Inbox")
                .navigationSubtitle("No date yet")
                .toolbar {
                    ToolbarItem {
                        Button("New Task", systemImage: "plus") { model.newTask() }
                            .help("New task (⌘N)")
                    }
                }
        }
        .frame(minWidth: 640, minHeight: 400)
        .focusedSceneValue(\.menuState, menuState)
        .onAppear {
            model.undoManager = undoManager
            focus = .list
        }
        .onChange(of: undoManager) { model.undoManager = $1 }
        .onChange(of: rows.map(\.id), initial: true) { model.ensureSelection(in: $1) }
        // Closing the editor hands focus back to the list, on the same row.
        .onChange(of: model.editingID) { if $1 == nil { focus = .list } }
        // Clicking away from the title keeps what was typed. Only for the row
        // that lost focus: ⌘N moves focus to a new row that must stay open.
        .onChange(of: focus) { old, new in
            if case .title(let id) = old, new != old, model.editingID == id { model.closeEditor() }
        }
        // Closing the window keeps an open title too (quitting: AppDelegate).
        .onDisappear { model.closeEditor() }
    }

    private func taskList(_ rows: [TodoItem]) -> some View {
        // The open row is drawn plain, not highlighted, so its title field
        // reads as a field; it stays selected in the model underneath.
        let selection = Binding(get: { model.editingID == nil ? model.selection : [] }, set: { model.selection = $0 })
        return ScrollViewReader { proxy in
        List(selection: selection) {
            ForEach(rows) { item in
                TaskRow(item: item, model: model, focus: $focus).tag(item.id)
            }
            .listRowSeparator(.hidden)
            .listRowInsets(rowInsets)
            if !rows.isEmpty {
                // No tag: not selectable, so arrows skip it.
                Button { model.newTask() } label: {
                    // Not tertiary: tertiary is under 4.5:1 (review M1).
                    Label("New task", systemImage: "plus").foregroundStyle(Color.metadata)
                }
                .buttonStyle(.plain)
                .frame(height: 28)
                .listRowSeparator(.hidden)
                .listRowInsets(rowInsets)
            }
        }
        .environment(\.defaultMinListRowHeight, 28)
        .focused($focus, equals: .list)
        .contextMenu(forSelectionType: UUID.self) { ids in
            Button(model.rows().filter { ids.contains($0.id) }.allSatisfy { $0.status == .done } ? "Mark as Todo" : "Mark as Done") {
                model.toggleDone(ids)
            }
            Divider()
            Button("Delete") {
                model.selection = ids
                model.deleteSelection()
            }
        } primaryAction: { ids in
            // Return and double-click open the row.
            if ids.count == 1 { model.openTask(ids.first) }
        }
        // Bare keys: list only, never while a title is being edited, never
        // with a modifier other than Shift (RESEARCH Part 2, 3).
        .onKeyPress(keys: [.space, "j", "k"]) { press in
            guard model.editingID == nil, press.modifiers.subtracting(.shift).isEmpty else { return .ignored }
            switch press.key {
            case .space: model.toggleDone()
            case "j": model.moveSelection(by: 1)
            default: model.moveSelection(by: -1)
            }
            return .handled
        }
        // ⌫ reaches the list as deleteBackward, not as a key press.
        .onDeleteCommand { model.deleteSelection() }
        .overlay {
            // The List stays in the hierarchy so focus has somewhere to rest.
            if rows.isEmpty {
                ContentUnavailableView {
                    Label("Inbox is empty", systemImage: "tray")
                } description: {
                    Text("Tasks without a date land here.")
                } actions: {
                    Button("New Task") { model.newTask() }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        // List is lazy: a row off screen is never built, so the new row's
        // field would never take focus. Scroll to the open row, and to a
        // single selected row so J and K keep it in view (RESEARCH Part 2, 7).
        .onChange(of: model.editingID) { if let id = $1 { proxy.scrollTo(id) } }
        .onChange(of: model.selection) { if $1.count == 1, let id = $1.first { proxy.scrollTo(id) } }
        }
    }
}

struct TaskRow: View {
    let item: TodoItem
    @Bindable var model: ListModel
    var focus: FocusState<MainView.Focus?>.Binding
    @State private var titleSelection: TextSelection?

    var body: some View {
        let done = item.status == .done
        // A selected row draws its text in the hierarchical `.primary` style,
        // which turns white on the accent fill (PLAN 9.1). The row's
        // backgroundProminence was checked and is not `.increased` there.
        let selected = model.selection.contains(item.id) && model.editingID == nil
        HStack(spacing: 8) {
            Button { model.toggleDone([item.id]) } label: {
                StatusGlyph(status: item.status)
                    .frame(width: 20, height: 20)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, -2)
            .help(done ? "Mark as todo (Space)" : "Mark as done (Space)")
            .accessibilityHidden(true)

            if model.editingID == item.id {
                TextField("New task", text: $model.draft, selection: $titleSelection)
                    .textFieldStyle(.plain)
                    .focused(focus, equals: .title(item.id))
                    .onSubmit { model.closeEditor() }
                    .onExitCommand { model.closeEditor() }
                    // Focus set in the same update that inserts the field is
                    // often dropped; set it once it is on screen, then put the
                    // cursor at the end instead of selecting the title.
                    .task {
                        focus.wrappedValue = .title(item.id)
                        await Task.yield()
                        titleSelection = TextSelection(insertionPoint: model.draft.endIndex)
                    }
            } else {
                // On the accent fill text is white (PLAN 9.1). Elsewhere a Done
                // title is grey metadata, not tertiary (under 4.5:1); the
                // strikethrough says Done.
                Text(item.title)
                    .strikethrough(done)
                    .foregroundStyle(done && !selected ? AnyShapeStyle(Color.metadata) : AnyShapeStyle(.primary))
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if let url = item.url, let host = ListRules.hostLabel(url) {
                Link(destination: url) {
                    Label(host, systemImage: "link")
                        .labelStyle(.titleAndIcon)
                        .imageScale(.small)
                }
                .font(.subheadline)
                .foregroundStyle(selected ? AnyShapeStyle(.primary) : AnyShapeStyle(Color.metadata))
                .help("Open link")
            }
        }
        .frame(height: 28)
        .modifier(RowAccessibility(item: item, model: model, isOpen: model.editingID == item.id))
    }
}

/// A closed row is one VoiceOver element ("Call the bank, to do, has link")
/// with its actions. An open row is left alone so its title field is reachable.
private struct RowAccessibility: ViewModifier {
    let item: TodoItem
    let model: ListModel
    let isOpen: Bool

    func body(content: Content) -> some View {
        if isOpen {
            content
        } else {
            let done = item.status == .done
            content
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(item.title), \(done ? "done" : item.status == .inProgress ? "in progress" : "to do")\(item.url == nil ? "" : ", has link")")
                .accessibilityAction(named: done ? "Mark as todo" : "Mark as done") { model.toggleDone([item.id]) }
                .accessibilityAction(named: "Delete") {
                    model.selection = [item.id]
                    model.deleteSelection()
                }
        }
    }
}

/// Three shapes, so status is never colour alone (PLAN 8.5).
struct StatusGlyph: View {
    let status: Status

    var body: some View {
        switch status {
        case .todo:
            Image(systemName: "circle").foregroundStyle(.tertiary)
        case .inProgress:
            Image(systemName: "circle.lefthalf.filled").foregroundStyle(.orange)
        case .done:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, .green)
        }
    }
}

extension Color {
    /// Grey for host labels, Done titles and "+ New task": PLAN 9.1's
    /// secondary (#5C5C61 light, #AEAEB2 dark, 6.5:1 and 8.6:1). The system's
    /// secondaryLabelColor measured 3.9:1 on white, under the 4.5:1 text
    /// minimum. With Increase Contrast it becomes the label colour.
    static let metadata = Color(nsColor: NSColor(name: "metadata") { appearance in
        if NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast { return .labelColor }
        let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return dark ? NSColor(srgbRed: 0xAE / 255, green: 0xAE / 255, blue: 0xB2 / 255, alpha: 1)
            : NSColor(srgbRed: 0x5C / 255, green: 0x5C / 255, blue: 0x61 / 255, alpha: 1)
    })
}
