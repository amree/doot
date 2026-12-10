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

    @Test func seedDemoIsItsOwnStep() throws {
        #expect(try DriveStep.parse("seed demo\nseed 3") == [.seedDemo, .seed(count: 3)])
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("seed demos") }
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
            expect view "Upcoming"
            expect due "Send November invoice" 2026-12-11
            expect due "Call the bank" none
            expect sections "In progress | Overdue | Today"
            expect counts 3 4 10
            expect popover open
            key cmd+shift+}
            """) == [
            .now(year: 2026, month: 12, day: 11),
            .expect(.status("ENG-482 Fix webhook retry", .inProgress)),
            .expect(.view("Upcoming")),
            .expect(.due("Send November invoice", "2026-12-11")), .expect(.due("Call the bank", nil)),
            .expect(.sections("In progress | Overdue | Today")),
            .expect(.counts([3, 4, 10])), .expect(.popover(true)),
            .key(.init(modifiers: [.cmd, .shift], key: "}")),
        ])
    }

    @Test func rejectsBadExpectations() {
        for line in ["now tomorrow", "expect due Call 2026", "expect due \"Call\" soon", "expect counts 1 x", "expect popover maybe", "expect count many", "expect focus window", "expect colour red", "expect done", "appearance blue", "seed 0"] {
            #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse(line) }
        }
    }
}

@Suite struct DriveScriptCaptureTests {
    @Test func parsesCaptureAndSettingsSteps() throws {
        let steps = try DriveStep.parse("""
            hotkey
            unhide
            activate com.apple.finder
            menuitem Fetch Link Titles
            settings reset
            shot panel a.png
            shot window b.png
            expect panel open
            expect capture "Buy milk"
            expect capture none
            expect chip "Fri 11 Dec"
            expect chip none
            expect hints "Esc Close"
            expect active no
            expect shortcut "⌥Space"
            expect setting fetch off
            expect window "Doot Settings"
            expect focus panel
            expect mainwindow hidden
            expect hotkey registered
            expect appearance dark
            expect note "Ask for Dev"
            expect note none
            """)
        #expect(steps == [
            .hotkey, .unhide, .activate("com.apple.finder"), .menuItem("Fetch Link Titles"), .settingsReset,
            .shotPanel("a.png"), .shotWindow("b.png"),
            .expect(.panel(true)), .expect(.capture("Buy milk")), .expect(.capture(nil)), .expect(.chip("Fri 11 Dec")), .expect(.chip(nil)), .expect(.hints("Esc Close")), .expect(.active(false)),
            .expect(.shortcut("⌥Space")), .expect(.setting("fetch", false)), .expect(.window("Doot Settings")),
            .expect(.focus("panel")), .expect(.mainWindow(false)), .expect(.hotkeyRegistered),
            .expect(.appearance("dark")), .expect(.note("Ask for Dev")), .expect(.note(nil)),
        ])
    }

    @Test func rejectsBadCaptureSteps() {
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("settings open") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("expect setting wifi on") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("expect active maybe") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("expect hotkey pressed") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("expect appearance sepia") }
    }

    @Test func parsesLinkSteps() throws {
        let steps = try DriveStep.parse("""
        paste https://linear.app/a/issue/ENG-1
        paste see https://a.com | A page
        clipboard link
        expect link "linear.app/a/issue/ENG-1"
        expect link none
        expect added "Call"
        expect fetches 1
        expect requests 2
        expect opened none
        """)
        #expect(steps == [.paste("https://linear.app/a/issue/ENG-1", title: nil), .paste("see https://a.com", title: "A page"),
                          .clipboard(true), .expect(.link("linear.app/a/issue/ENG-1")), .expect(.link(nil)),
                          .expect(.added("Call")), .expect(.fetches(1)), .expect(.requests(2)), .expect(.opened(nil))])
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("clipboard maybe") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("expect fetches x") }
    }

    @Test func parsesSize() throws {
        #expect(try DriveStep.parse("size 720 500") == [.size(width: 720, height: 500)])
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("size 720") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("size wide 500") }
        #expect(try DriveStep.parse("expect searchfield shown\nexpect searchfield button\nexpect width 660")
                == [.expect(.searchField(true)), .expect(.searchField(false)), .expect(.width(660))])
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("expect searchfield maybe") }
    }

    @Test func parsesAlerts() throws {
        #expect(try DriveStep.parse("alert confirm\nalert cancel") == [.alert(confirm: true), .alert(confirm: false)])
        #expect(try DriveStep.parse("expect alert \"Delete “X” immediately?\"\nexpect alert none\nexpect deleted 3")
                == [.expect(.alert("Delete “X” immediately?")), .expect(.alert(nil)), .expect(.deleted(3))])
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("alert maybe") }
        #expect(throws: DriveStep.ParseError.self) { try DriveStep.parse("expect deleted x") }
    }
}
