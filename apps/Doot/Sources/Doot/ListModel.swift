import DootCore
import Foundation
import Observation
import SwiftData

/// The main window's state and every task command. The menu bar, the list's
/// keys, the toolbar and drive mode all call these same methods.
///
/// Undo is registered here, not by SwiftData (`isUndoEnabled`), so each
/// action has a name ("Undo Delete Task") and undo can select what it restored.
@Observable
final class ListModel {
    let context: ModelContext
    /// The window's undo manager, set by the view.
    @ObservationIgnored var undoManager: UndoManager?
    /// Injectable clock: snapshots pin "today" to Thursday 10 December 2026.
    @ObservationIgnored var now: () -> Date = { .now }
    @ObservationIgnored var calendar = Calendar.current

    var selection: Set<UUID> = []
    /// The row open for editing, if any. Its draft title lives in `draft`.
    private(set) var editingID: UUID?
    var draft = ""
    /// A task made by ⌘N that has not been closed yet: discarded if left empty.
    private var editingIsNew = false

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: Reading

    /// The Inbox in display order: undated, Done only until the end of its day.
    func rows(from items: [TodoItem]) -> [TodoItem] {
        let now = now()
        return items
            .filter { $0.due == nil && ListRules.isVisible(status: $0.status, completedAt: $0.completedAt, now: now, calendar: calendar) }
            .sorted { ListRules.precedes(due: $0.due, createdAt: $0.createdAt, due: $1.due, createdAt: $1.createdAt) }
    }

    func rows() -> [TodoItem] {
        rows(from: (try? context.fetch(FetchDescriptor<TodoItem>(predicate: #Predicate { $0.due == nil }))) ?? [])
    }

    var selectedItems: [TodoItem] {
        rows().filter { selection.contains($0.id) }
    }

    var hasSelection: Bool { !selection.isEmpty }

    var selectionIsAllDone: Bool {
        let items = selectedItems
        return !items.isEmpty && items.allSatisfy { $0.status == .done }
    }

    // MARK: Commands

    /// ⌘N, the toolbar +, and "+ New task": add a row at the bottom and open it.
    func newTask() {
        closeEditor()
        let item = TodoItem(title: "", createdAt: now())
        context.insert(item)
        save()
        selection = [item.id]
        editingID = item.id
        editingIsNew = true
        draft = ""
    }

    /// Return or double-click on a row.
    func openTask(_ id: UUID? = nil) {
        guard let id = id ?? rows().first(where: { selection.contains($0.id) })?.id,
              let item = item(id) else { return }
        closeEditor()
        selection = [id]
        editingID = id
        editingIsNew = false
        draft = item.title
    }

    /// Return, Esc, ⌘↩ or focus leaving the field: keep the title. An empty
    /// new task is discarded; an emptied existing title is left as it was.
    func closeEditor() {
        guard let id = editingID else { return }
        editingID = nil
        guard let item = item(id) else { return }
        let title = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if editingIsNew {
            if title.isEmpty {
                let order = rows().map(\.id)
                context.delete(item)
                selection = ListRules.selection(afterRemoving: [id], from: order).map { [$0] } ?? []
            } else {
                item.title = title
                registerUndo("New Task") { $0.delete([id], name: "New Task") }
            }
        } else if !title.isEmpty, title != item.title {
            let old = TodoFields(item)
            item.title = title
            registerUndo("Edit Title") { $0.replace([old], name: "Edit Title") }
        }
        editingIsNew = false
        save()
    }

    /// Space, ⌘K and the status circle: Done ↔ Todo for the whole selection.
    /// With a title open it marks the open task and leaves the title open, so
    /// the title commits later as an undo step of its own.
    func toggleDone(_ ids: Set<UUID>? = nil) {
        let items = rows().filter { (ids ?? selection).contains($0.id) }
        guard !items.isEmpty else { return }
        let new = Status.toggledDone(items.map(\.status))
        let old = items.map(TodoFields.init)
        items.forEach { $0.setStatus(new, now: now()) }
        save()
        let name = new == .done ? "Mark as Done" : "Mark as Todo"
        registerUndo(name) { $0.replace(old, name: name) }
    }

    /// ⌫ on the list, ⌘⌫ anywhere, Edit > Delete. No confirmation; undo instead.
    func deleteSelection() {
        // The new task being written is discarded, with no undo step.
        if editingIsNew, let id = editingID, selection == [id] {
            draft = ""
            closeEditor()
            return
        }
        // Anything else (the context menu, VoiceOver) deletes what was asked for.
        let requested = selection
        closeEditor()
        selection = requested
        let order = rows().map(\.id)
        let ids = selection.intersection(order)
        guard !ids.isEmpty else { return }
        delete(ids, name: ids.count == 1 ? "Delete Task" : "Delete \(ids.count) Tasks")
    }

    /// J / K.
    func moveSelection(by delta: Int) {
        if let id = ListRules.move(selection, in: rows().map(\.id), by: delta) { selection = [id] }
    }

    /// The list always has a selection when it has rows.
    func ensureSelection(in order: [UUID]) {
        let kept = ListRules.ensureSelection(selection, in: order)
        if kept != selection { selection = kept }
    }

    // MARK: Undoable primitives (each registers its own inverse)

    private func delete(_ ids: Set<UUID>, name: String) {
        let order = rows().map(\.id)
        let gone = ids.compactMap(item)
        let fields = gone.map(TodoFields.init)
        gone.forEach(context.delete)
        save()
        selection = ListRules.selection(afterRemoving: ids, from: order).map { [$0] } ?? []
        registerUndo(name) { $0.insert(fields, name: name) }
    }

    private func insert(_ fields: [TodoFields], name: String) {
        fields.forEach { context.insert($0.makeItem()) }
        save()
        let ids = Set(fields.map(\.id))
        selection = ids
        registerUndo(name) { $0.delete(ids, name: name) }
    }

    private func replace(_ fields: [TodoFields], name: String) {
        let pairs = fields.compactMap { f in item(f.id).map { (f, $0) } }
        let current = pairs.map { TodoFields($0.1) }
        pairs.forEach { $0.0.apply(to: $0.1) }
        save()
        selection = Set(pairs.map(\.0.id))
        registerUndo(name) { $0.replace(current, name: name) }
    }

    // MARK: Helpers

    private func item(_ id: UUID) -> TodoItem? {
        try? context.fetch(FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })).first
    }

    private func registerUndo(_ name: String, _ action: @escaping @MainActor (ListModel) -> Void) {
        guard let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { action(model) }
        }
        undoManager.setActionName(name)
    }

    private func save() {
        do { try context.save() } catch { print("Doot: save failed: \(error)") }
    }
}
