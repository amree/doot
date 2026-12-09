import Testing
import DootCore

@Suite struct CaptureRulesTests {
    @Test func blankSavesNothing() {
        #expect(CaptureRules.title("") == nil)
        #expect(CaptureRules.title("  \n\t ") == nil)
    }

    @Test func trimsAndJoinsLines() {
        #expect(CaptureRules.title("  Buy milk ") == "Buy milk")
        #expect(CaptureRules.title("Fix login\nredirect\r\n  now\tplease") == "Fix login redirect now please")
    }
}
