import Foundation

/// Where the SwiftData store lives. The app reads the `DOOT_STORE` environment
/// variable in debug builds only and passes its value here; release builds
/// always use `.standard`.
public enum StoreLocation: Equatable, Sendable {
    /// The app's own store, in its Application Support directory.
    case standard
    /// Nothing is written to disk.
    case memory
    /// A store file at this URL.
    case file(URL)

    /// `nil` or blank means `.standard`, `memory` means `.memory`, and anything
    /// else is a file path.
    public init(override: String?) {
        let value = override?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        switch value {
        case "": self = .standard
        case "memory": self = .memory
        default: self = .file(URL(fileURLWithPath: value))
        }
    }
}
