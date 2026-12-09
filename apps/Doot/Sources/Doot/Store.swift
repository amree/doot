import DootCore
import Foundation
import SwiftData

enum Store {
    /// `DOOT_STORE` (a path, or `memory`) redirects the store in debug builds
    /// only, so nothing outside the container can move a release build's data.
    static var location: StoreLocation {
        #if DEBUG
        let location = StoreLocation(override: ProcessInfo.processInfo.environment["DOOT_STORE"])
        // The test tools never open the real store, however they are launched:
        // snapshots are always in memory; drive is in memory unless DOOT_STORE
        // names a file (to check that tasks survive a relaunch).
        let args = CommandLine.arguments
        if args.contains("--snapshots") { return .memory }
        if args.contains("--drive"), case .file = location { return location }
        if args.contains("--drive") { return .memory }
        return location
        #else
        .standard
        #endif
    }

    static let container: ModelContainer = {
        do {
            return try make(location)
        } catch {
            fatalError("Could not open the store: \(error)")
        }
    }()

    static func make(_ location: StoreLocation) throws -> ModelContainer {
        let schema = Schema([TodoItem.self])
        let url: URL
        switch location {
        case .memory:
            return try ModelContainer(
                for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
        case .file(let override):
            url = override
        case .standard:
            // An explicit URL, never SwiftData's shared `default.store`.
            url = URL.applicationSupportDirectory.appending(path: "Doot/Doot.store")
        }
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
    }
}
