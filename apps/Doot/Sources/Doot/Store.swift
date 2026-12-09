import DootCore
import Foundation
import SwiftData

enum Store {
    /// `DOOT_STORE` (a path, or `memory`) redirects the store in debug builds
    /// only, so nothing outside the container can move a release build's data.
    static var location: StoreLocation {
        #if DEBUG
        StoreLocation(override: ProcessInfo.processInfo.environment["DOOT_STORE"])
        #else
        .standard
        #endif
    }

    static let container: ModelContainer = {
        // M1 adds TodoItem to the schema.
        let schema = Schema([])
        do {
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
        } catch {
            fatalError("Could not open the store: \(error)")
        }
    }()
}
