import Foundation

struct ProviderConfiguration: Codable, Equatable, Identifiable, Sendable {
    let id: ProviderID
    var isEnabled: Bool
    var refreshIntervalHours: Double
    var resetDay: Int
    var quotas: [String: Double]
    var fields: [String: String]

    static func defaults(for providerID: ProviderID) -> ProviderConfiguration {
        switch providerID {
        case .exa:
            return ProviderConfiguration(
                id: .exa,
                isEnabled: false,
                refreshIntervalHours: 6,
                resetDay: 1,
                quotas: [
                    "costUSD": 0,
                    "operations": 1_000
                ],
                fields: ["apiKeyID": ""]
            )
        case .browserbase:
            return ProviderConfiguration(
                id: .browserbase,
                isEnabled: false,
                refreshIntervalHours: 6,
                resetDay: 1,
                quotas: [
                    "browserMinutes": 60,
                    "proxyBytes": 0
                ],
                fields: ["projectID": ""]
            )
        }
    }
}

struct NotificationSettings: Codable, Equatable, Sendable {
    var isEnabled = true
    var thresholds: [Double] = [0.75, 0.90, 1.0]
    var notifyProjectedExhaustion = true
}

struct AppConfiguration: Codable, Equatable, Sendable {
    var providers: [ProviderConfiguration]
    var notifications: NotificationSettings

    static let defaultValue = AppConfiguration(
        providers: ProviderID.allCases.map(ProviderConfiguration.defaults),
        notifications: NotificationSettings()
    )

    func provider(_ id: ProviderID) -> ProviderConfiguration {
        providers.first(where: { $0.id == id }) ?? .defaults(for: id)
    }
}
