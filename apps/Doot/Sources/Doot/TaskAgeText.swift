import DootCore
import SwiftUI

extension ListModel {
    /// The row's age ("3w", "added 3 weeks ago"), where `TaskAge` shows one.
    func age(_ item: TodoItem) -> (short: String, spoken: String)? {
        guard TaskAge.shows(in: view, searching: isSearching, status: item.status, deleted: item.deletedAt != nil)
        else { return nil }
        return TaskAge.text(createdAt: item.createdAt, now: today, calendar: calendar)
    }
}

/// A closed row's age in Anytime and All, grey metadata left of the due
/// text (user request, 2026-12-15). The row's label says it for VoiceOver.
struct TaskAgeText: View {
    let item: TodoItem
    let model: ListModel
    /// The row's grey, white on a selected row.
    let style: AnyShapeStyle

    var body: some View {
        if let age = model.age(item) {
            Text(age.short).monospacedDigit()
                .font(.subheadline)
                .foregroundStyle(style)
                .help("Added \(DateRules.format(item.createdAt, "d MMM yyyy", model.calendar))")
        }
    }
}
