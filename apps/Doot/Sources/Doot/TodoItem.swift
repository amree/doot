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
    /// The due day as yyyymmdd (`CalendarDay.rawValue`): a calendar day, the
    /// same wherever you are, not an instant. `nil` = Inbox.
    var dueDay: Int?
    var url: URL?
    var createdAt: Date
    /// Set when status becomes Done, cleared otherwise.
    var completedAt: Date?

    init(id: UUID = UUID(), title: String, status: Status = .todo, due: CalendarDay? = nil, url: URL? = nil,
         createdAt: Date = .now, completedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.statusRaw = status.rawValue
        self.dueDay = due?.rawValue
        self.url = url
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    var status: Status {
        Status(rawValue: statusRaw) ?? .todo
    }

    var due: CalendarDay? {
        get { dueDay.flatMap(CalendarDay.init(rawValue:)) }
        set { dueDay = newValue?.rawValue }
    }

    func setStatus(_ new: Status, now: Date) {
        guard new != status else { return }
        statusRaw = new.rawValue
        completedAt = new == .done ? now : nil
    }
}

/// A copy of every field: what undo puts back.
struct TodoFields {
    var id: UUID, title: String, statusRaw: String, dueDay: Int?, url: URL?, createdAt: Date, completedAt: Date?

    init(_ item: TodoItem) {
        (id, title, statusRaw, dueDay, url, createdAt, completedAt) =
            (item.id, item.title, item.statusRaw, item.dueDay, item.url, item.createdAt, item.completedAt)
    }

    func apply(to item: TodoItem) {
        (item.title, item.statusRaw, item.dueDay, item.url, item.createdAt, item.completedAt) =
            (title, statusRaw, dueDay, url, createdAt, completedAt)
    }

    func makeItem() -> TodoItem {
        let item = TodoItem(id: id, title: title)
        apply(to: item)
        return item
    }
}
