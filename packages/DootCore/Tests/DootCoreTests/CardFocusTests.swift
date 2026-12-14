import Foundation
import Testing
@testable import DootCore

/// User report 2026-12-14: a click anywhere inside an open ⌘N card closed it.
@Suite struct CardFocusTests {
    let t = Date(timeIntervalSince1970: 1_000)

    @Test func leavingClosesTheCard() {
        #expect(CardFocus.closes(cardHasKeys: false, popoverOpen: false, lastClickInside: nil, now: t))
        // An old click inside does not keep it open.
        #expect(CardFocus.closes(cardHasKeys: false, popoverOpen: false, lastClickInside: t - 5, now: t))
    }

    @Test func aClickInsideTheCardIsNotLeaving() {
        #expect(!CardFocus.closes(cardHasKeys: false, popoverOpen: false, lastClickInside: t - 0.15, now: t))
        #expect(!CardFocus.closes(cardHasKeys: false, popoverOpen: false, lastClickInside: t - 0.3, now: t))
        // Just over the grace, or a click "after" now (a clock change): leaving.
        #expect(CardFocus.closes(cardHasKeys: false, popoverOpen: false, lastClickInside: t - 0.31, now: t))
        #expect(CardFocus.closes(cardHasKeys: false, popoverOpen: false, lastClickInside: t + 0.1, now: t))
    }

    @Test func keysInTheCardOrItsPopoverKeepItOpen() {
        #expect(!CardFocus.closes(cardHasKeys: true, popoverOpen: false, lastClickInside: nil, now: t))
        #expect(!CardFocus.closes(cardHasKeys: false, popoverOpen: true, lastClickInside: nil, now: t))
    }
}
