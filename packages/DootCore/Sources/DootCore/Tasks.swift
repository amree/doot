import Foundation

/// Every field of a task (PLAN 3.1), as a value: what `ListState` reads and
/// what undo puts back. The app maps its SwiftData `TodoItem` to and from it.
public struct TaskRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var status: Status
    /// A calendar day; nil = Inbox.
    public var due: CalendarDay?
    public var url: URL?
    public var createdAt: Date
    /// Set when status becomes Done, cleared otherwise.
    public var completedAt: Date?
    /// Plain text under the title (RESEARCH Part 5, option B); "" = none.
    public var note: String
    /// Set when the task is moved to Recently Deleted, nil otherwise
    /// (`RecentlyDeleted`). Every other field is kept, so Recover puts it back.
    public var deletedAt: Date?

    public init(id: UUID = UUID(), title: String, status: Status = .todo, due: CalendarDay? = nil, url: URL? = nil,
                createdAt: Date, completedAt: Date? = nil, note: String = "", deletedAt: Date? = nil) {
        (self.id, self.title, self.status, self.due, self.url, self.createdAt, self.completedAt, self.note, self.deletedAt) =
            (id, title, status, due, url, createdAt, completedAt, note, deletedAt)
    }

    public var isDeleted: Bool { deletedAt != nil }

    public mutating func setStatus(_ new: Status, now: Date) {
        guard new != status else { return }
        status = new
        completedAt = new == .done ? now : nil
    }
}

/// One write to the store.
public enum StoreChange: Equatable, Sendable {
    case insert(TaskRecord)
    case update(TaskRecord)
    case delete(UUID)
}

/// One undo (or redo) step, as data: the name ("Undo Delete Task") and its
/// parts. One key press can make several parts (⌘⌫ with an edited card
/// open commits the title, then deletes); like the registrations of one
/// `UndoManager` group, they are undone last first.
public struct UndoStep: Equatable, Sendable {
    public var name: String
    public var parts: [Part]

    public enum Part: Equatable, Sendable {
        /// Put these fields back on the tasks that still exist, with their
        /// place: `kept` were Done from In progress today, `inPlace` started
        /// in place (`ListState.keptInProgress`, `.keptInPlace`).
        case restore([TaskRecord], kept: Set<UUID> = [], inPlace: Set<UUID> = [])
        /// Insert these tasks again.
        case reinsert([TaskRecord])
        /// Delete these tasks.
        case remove(Set<UUID>)
        /// Undo of Esc on a new task with text: back, open with its whole
        /// draft (text, removed and pasted ranges, chip).
        case reopenNew(TaskRecord, draft: CaptureDraft)
        /// Its redo: discard it again.
        case discardNew(TaskRecord, draft: CaptureDraft)
    }

    public init(name: String, parts: [Part]) {
        (self.name, self.parts) = (name, parts)
    }

    /// Every task this step names: the purge leaves these alone, so no undo
    /// step ever points at a task that is gone for good.
    public var ids: Set<UUID> {
        parts.reduce(into: []) { all, part in
            switch part {
            case .restore(let records, _, _), .reinsert(let records): all.formUnion(records.map(\.id))
            case .remove(let ids): all.formUnion(ids)
            case .reopenNew(let r, _), .discardNew(let r, _): all.insert(r.id)
            }
        }
    }
}

/// What an action asks of the app: the store writes, at most one undo step
/// to register, and a new task's card to open on the next run-loop turn
/// (opened inside an undo, its title never took the keys).
public struct ListEffect: Equatable, Sendable {
    public var changes: [StoreChange] = []
    public var undo: UndoStep?
    public var reopen: ListState.Editor?
    /// A permanent delete (Delete Immediately, Empty, the 30-day purge):
    /// the app clears the window's undo stack, whose steps may name tasks
    /// that are gone for good.
    public var clearsUndo = false

    public init(changes: [StoreChange] = [], undo: UndoStep? = nil, reopen: ListState.Editor? = nil, clearsUndo: Bool = false) {
        (self.changes, self.undo, self.reopen, self.clearsUndo) = (changes, undo, reopen, clearsUndo)
    }
}

public extension Array where Element == TaskRecord {
    mutating func apply(_ changes: [StoreChange]) {
        for change in changes {
            switch change {
            case .insert(let r): append(r)
            case .update(let r): if let i = firstIndex(where: { $0.id == r.id }) { self[i] = r }
            case .delete(let id): removeAll { $0.id == id }
            }
        }
    }
}
