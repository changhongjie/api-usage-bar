import Foundation

enum ProviderID: String, Codable, CaseIterable, Identifiable, Sendable {
    case exa
    case browserbase

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .exa: "Exa"
        case .browserbase: "Browserbase"
        }
    }

    var systemImage: String {
        switch self {
        case .exa: "sparkle.magnifyingglass"
        case .browserbase: "macwindow"
        }
    }
}
