import Foundation

/// A task's status. `TodoItem` stores the raw value so `#Predicate` can filter on it.
public enum Status: String, Codable, CaseIterable, Sendable {
    case todo, inProgress, done

    /// What "toggle Done" (Space, ⌘K) sets on a selection: Todo if every
    /// selected task is already Done, otherwise Done.
    public static func toggledDone(_ statuses: [Status]) -> Status {
        !statuses.isEmpty && statuses.allSatisfy { $0 == .done } ? .todo : .done
    }

    /// What "toggle In progress" (P, ⇧⌘K) sets: Todo if every selected task
    /// is already In progress, otherwise In progress.
    public static func toggledInProgress(_ statuses: [Status]) -> Status {
        !statuses.isEmpty && statuses.allSatisfy { $0 == .inProgress } ? .todo : .inProgress
    }

    /// The name on chips and menus: "Todo", "In progress", "Done".
    public var title: String {
        switch self {
        case .todo: "Todo"
        case .inProgress: "In progress"
        case .done: "Done"
        }
    }
}
