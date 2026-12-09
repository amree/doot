import Foundation
import Testing
@testable import DootCore

@Suite struct StoreLocationTests {
    @Test func unsetOrBlankIsStandard() {
        #expect(StoreLocation(override: nil) == .standard)
        #expect(StoreLocation(override: "") == .standard)
        #expect(StoreLocation(override: "  \n") == .standard)
    }

    @Test func memoryKeyword() {
        #expect(StoreLocation(override: "memory") == .memory)
    }

    @Test func anythingElseIsAFilePath() {
        #expect(StoreLocation(override: "/tmp/doot/Doot.store") == .file(URL(fileURLWithPath: "/tmp/doot/Doot.store")))
    }
}
