import Testing
@testable import DootCore

@Suite struct DriveScriptTests {
    @Test func parsesEveryStepAndSkipsCommentsAndBlanks() throws {
        let steps = try DriveStep.parse("""
            # flow
            seed

            key cmd+n
            type  Pick up jacket k
            key Return
            wait 0.5
            shot out/a.png
            menu
            """)
        #expect(steps == [
            .seed(count: nil),
            .key(.init(modifiers: [.cmd], key: "n")),
            .type(" Pick up jacket k"),
            .key(.init(modifiers: [], key: "return")),
            .wait(0.5),
            .shot("out/a.png"),
            .menu,
        ])
    }

    @Test func modifiersCombine() throws {
        #expect(try DriveStep.parse("key shift+cmd+Z") == [.key(.init(modifiers: [.cmd, .shift], key: "z"))])
    }

    @Test func rejectsUnknownKeysModifiersAndCommands() {
        #expect(throws: DriveStep.ParseError(line: 2, text: "key hyper+a")) { try DriveStep.parse("seed\nkey hyper+a") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("key pagedown") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("click 10 10") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("wait soon") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("key") }
    }

    @Test func parsesSeedCountAppearanceAndExpectations() throws {
        #expect(try DriveStep.parse("""
            seed 30
            appearance light
            expect count 3
            expect selected "Call the bank"
            expect selected none
            expect done "Call the bank"
            expect todo Buy milk
            expect missing "Buy milk"
            expect editing ""
            expect editing none
            expect undo "Undo Delete Task"
            expect focus text
            """) == [
            .seed(count: 30), .appearance("light"),
            .expect(.count(3)), .expect(.selected("Call the bank")), .expect(.selected(nil)),
            .expect(.status("Call the bank", .done)), .expect(.status("Buy milk", .todo)),
            .expect(.missing("Buy milk")), .expect(.editing("")), .expect(.editing(nil)),
            .expect(.undo("Undo Delete Task")), .expect(.focus("text")),
        ])
    }

    @Test func parsesM2Steps() throws {
        #expect(try DriveStep.parse("""
            now 2026-12-11
            expect inprogress "ENG-482 Fix webhook retry"
            expect view "This Week"
            expect due "Send November invoice" 2026-12-11
            expect due "Call the bank" none
            expect sections "In progress | Overdue | Today"
            expect counts 3 4 6 3 11 2
            expect popover open
            key cmd+shift+}
            """) == [
            .now(year: 2026, month: 12, day: 11),
            .expect(.status("ENG-482 Fix webhook retry", .inProgress)),
            .expect(.view("This Week")),
            .expect(.due("Send November invoice", "2026-12-11")), .expect(.due("Call the bank", nil)),
            .expect(.sections("In progress | Overdue | Today")),
            .expect(.counts([3, 4, 6, 3, 11, 2])), .expect(.popover(true)),
            .key(.init(modifiers: [.cmd, .shift], key: "}")),
        ])
    }

    @Test func rejectsBadExpectations() {
        for line in ["now tomorrow", "expect due Call 2026", "expect due \"Call\" soon", "expect counts 1 x", "expect popover maybe", "expect count many", "expect focus sidebar", "expect colour red", "expect done", "appearance blue", "seed 0"] {
            #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse(line) }
        }
    }
}
