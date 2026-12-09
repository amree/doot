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
            .seed,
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
}
