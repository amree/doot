import DootCore
import Foundation
import SwiftData
import Testing
@testable import Doot

/// Undo snapshots a task as a `TaskRecord`. A field on `TodoItem` that the
/// record does not carry would survive an edit and be lost by delete then
/// ⌘Z (refactor review should-fix 2), so both sides must list the same fields.
@Suite struct TodoItemRecordTests {
    /// Stored names that differ from the record's.
    let renamed = ["statusRaw": "status", "dueDay": "due", "plannedDayRaw": "plannedDay"]

    @Test func everyStoredFieldIsInTheRecord() throws {
        let stored = Set(Schema([TodoItem.self]).entities.first!.properties.map { renamed[$0.name] ?? $0.name })
        let record = Set(Mirror(reflecting: TaskRecord(title: "", createdAt: .now)).children.compactMap(\.label))
        #expect(stored == record)
    }

    @Test func roundTripKeepsEveryField() throws {
        let container = try Store.make(.memory)
        let r = TaskRecord(title: "Pay rent", status: .done, due: CalendarDay(year: 2026, month: 12, day: 24),
                           url: URL(string: "https://example.com/a"), createdAt: Date(timeIntervalSince1970: 1_000),
                           completedAt: Date(timeIntervalSince1970: 2_000), note: "Ask for Dev\nQuote Q-2291",
                           deletedAt: Date(timeIntervalSince1970: 4_000), leftInbox: true,
                           sortIndex: 12.5, plannedDay: CalendarDay(year: 2026, month: 12, day: 15))
        let item = TodoItem(r)
        container.mainContext.insert(item)
        try container.mainContext.save()
        #expect(item.record == r)
        var changed = r
        (changed.title, changed.status, changed.due, changed.url, changed.createdAt, changed.completedAt, changed.note,
         changed.deletedAt, changed.leftInbox, changed.sortIndex) =
            ("Other", .inProgress, nil, nil, Date(timeIntervalSince1970: 3_000), nil, "", nil, false, nil)
        changed.plannedDay = nil
        item.apply(changed)
        #expect(item.record == changed)
        let fetched = try container.mainContext.fetch(FetchDescriptor<TodoItem>()).first!
        #expect(fetched.record == changed)
    }
}
