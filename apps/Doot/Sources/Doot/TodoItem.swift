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
    /// Plain text under the title (M6); "" = none. The default makes it a
    /// lightweight migration for stores from before M6.
    var note: String = ""

    init(id: UUID = UUID(), title: String, status: Status = .todo, due: CalendarDay? = nil, url: URL? = nil,
         createdAt: Date = .now, completedAt: Date? = nil, note: String = "") {
        self.id = id
        self.title = title
        self.statusRaw = status.rawValue
        self.dueDay = due?.rawValue
        self.url = url
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.note = note
    }

    var status: Status {
        Status(rawValue: statusRaw) ?? .todo
    }

    var due: CalendarDay? {
        get { dueDay.flatMap(CalendarDay.init(rawValue:)) }
        set { dueDay = newValue?.rawValue }
    }
}

extension TodoItem {
    convenience init(_ r: TaskRecord) {
        self.init(id: r.id, title: r.title, status: r.status, due: r.due, url: r.url, createdAt: r.createdAt,
                  completedAt: r.completedAt, note: r.note)
    }

    /// Every field, as `ListState` reads it and undo puts it back.
    var record: TaskRecord {
        TaskRecord(id: id, title: title, status: status, due: due, url: url, createdAt: createdAt, completedAt: completedAt,
                   note: note)
    }

    func apply(_ r: TaskRecord) {
        (title, statusRaw, due, url, createdAt, completedAt, note) =
            (r.title, r.status.rawValue, r.due, r.url, r.createdAt, r.completedAt, r.note)
    }
}
