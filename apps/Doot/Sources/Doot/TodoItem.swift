import DootCore
import Foundation
import SwiftData

/// The one model (PLAN 3.1). Every field the plan lists is here from M1 so
/// later milestones need no migration. Not `Task`: that is Swift concurrency's.
@Model
final class TodoItem {
    var id: UUID
    var title: String
    /// Backs `status`; raw so `#Predicate` can filter on it.
    var statusRaw: String
    /// Date only: start of day in the user's calendar. `nil` = Inbox.
    var due: Date?
    var url: URL?
    var createdAt: Date
    /// Set when status becomes Done, cleared otherwise.
    var completedAt: Date?

    init(id: UUID = UUID(), title: String, status: Status = .todo, due: Date? = nil, url: URL? = nil,
         createdAt: Date = .now, completedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.statusRaw = status.rawValue
        self.due = due
        self.url = url
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    var status: Status {
        Status(rawValue: statusRaw) ?? .todo
    }

    func setStatus(_ new: Status, now: Date) {
        guard new != status else { return }
        statusRaw = new.rawValue
        completedAt = new == .done ? now : nil
    }
}

/// A copy of every field: what undo puts back.
struct TodoFields {
    var id: UUID, title: String, statusRaw: String, due: Date?, url: URL?, createdAt: Date, completedAt: Date?

    init(_ item: TodoItem) {
        (id, title, statusRaw, due, url, createdAt, completedAt) =
            (item.id, item.title, item.statusRaw, item.due, item.url, item.createdAt, item.completedAt)
    }

    func apply(to item: TodoItem) {
        (item.title, item.statusRaw, item.due, item.url, item.createdAt, item.completedAt) =
            (title, statusRaw, due, url, createdAt, completedAt)
    }

    func makeItem() -> TodoItem {
        let item = TodoItem(id: id, title: title)
        apply(to: item)
        return item
    }
}
