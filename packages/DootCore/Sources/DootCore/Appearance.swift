import Foundation

/// Settings > Appearance (M6, as WorkedEnough has it): follow the system, or
/// always light or dark, for every Doot window.
public enum Appearance: String, CaseIterable, Sendable {
    case system, light, dark

    /// The stored value; anything missing or unknown is System.
    public init(stored: String?) {
        self = stored.flatMap(Self.init(rawValue:)) ?? .system
    }

    public var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}
