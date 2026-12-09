import Testing
@testable import DootCore

@Suite struct StatusTests {
    @Test func toggleDoneMarksDoneUnlessAllAreDone() {
        #expect(Status.toggledDone([.todo]) == .done)
        #expect(Status.toggledDone([.inProgress]) == .done)
        #expect(Status.toggledDone([.done]) == .todo)
        #expect(Status.toggledDone([.done, .todo]) == .done)
        #expect(Status.toggledDone([.done, .done]) == .todo)
        #expect(Status.toggledDone([]) == .done)
    }

    @Test func toggleInProgressMarksInProgressUnlessAllAre() {
        #expect(Status.toggledInProgress([.todo]) == .inProgress)
        #expect(Status.toggledInProgress([.done]) == .inProgress)
        #expect(Status.toggledInProgress([.inProgress]) == .todo)
        #expect(Status.toggledInProgress([.inProgress, .todo]) == .inProgress)
    }

    @Test func rawValuesAreStable() {
        // Stored in the database; renaming a case would orphan saved tasks.
        #expect(Status.allCases.map(\.rawValue) == ["todo", "inProgress", "done"])
    }
}
