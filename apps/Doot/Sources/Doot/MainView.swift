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

    enum Focus: Hashable { case list, title }

    /// 28 pt rows with no padding above or below (PLAN 8.5).
    private let rowInsets = EdgeInsets(top: 0, leading: 2, bottom: 0, trailing: 8)

    private var menuState: MenuState {
        MenuState(selected: model.selection.count, editing: model.editingID != nil)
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
        // Clicking away from the title keeps what was typed.
        .onChange(of: focus) { old, new in
            if old == .title, new != .title, model.editingID != nil { model.closeEditor() }
        }
    }

    private func taskList(_ rows: [TodoItem]) -> some View {
        // The open row is drawn plain, not highlighted, so its title field
        // reads as a field; it stays selected in the model underneath.
        let selection = Binding(get: { model.editingID == nil ? model.selection : [] }, set: { model.selection = $0 })
        return List(selection: selection) {
            ForEach(rows) { item in
                TaskRow(item: item, model: model, focus: $focus).tag(item.id)
            }
            .listRowSeparator(.hidden)
            .listRowInsets(rowInsets)
            if !rows.isEmpty {
                // No tag: not selectable, so arrows skip it.
                Button { model.newTask() } label: {
                    Label("New task", systemImage: "plus").foregroundStyle(.tertiary)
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
    }
}

struct TaskRow: View {
    let item: TodoItem
    @Bindable var model: ListModel
    var focus: FocusState<MainView.Focus?>.Binding
    @State private var titleSelection: TextSelection?

    var body: some View {
        let done = item.status == .done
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
                    .focused(focus, equals: .title)
                    .onSubmit { model.closeEditor() }
                    .onExitCommand { model.closeEditor() }
                    // Focus set in the same update that inserts the field is
                    // often dropped; set it once it is on screen, then put the
                    // cursor at the end instead of selecting the title.
                    .task {
                        focus.wrappedValue = .title
                        await Task.yield()
                        titleSelection = TextSelection(insertionPoint: model.draft.endIndex)
                    }
            } else {
                Text(item.title)
                    .strikethrough(done)
                    .foregroundStyle(done ? .tertiary : .primary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if let url = item.url, let host = url.host() {
                Link(destination: url) {
                    Label(host.hasPrefix("www.") ? String(host.dropFirst(4)) : host, systemImage: "link")
                        .labelStyle(.titleAndIcon)
                        .imageScale(.small)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .help("Open link")
            }
        }
        .frame(height: 28)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.title), \(done ? "done" : item.status == .inProgress ? "in progress" : "to do")\(item.url == nil ? "" : ", has link")")
        .accessibilityAction(named: done ? "Mark as todo" : "Mark as done") { model.toggleDone([item.id]) }
        .accessibilityAction(named: "Delete") {
            model.selection = [item.id]
            model.deleteSelection()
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
