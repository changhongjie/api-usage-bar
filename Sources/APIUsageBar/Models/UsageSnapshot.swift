import Foundation

struct UsageSnapshot: Codable, Equatable, Sendable {
    let providerID: ProviderID
    let fetchedAt: Date
    let periodStart: Date
    let periodEnd: Date
    let metrics: [UsageMetric]

    func mostConstrainedMetric(configuration: ProviderConfiguration) -> UsageMetric? {
        metrics
            .filter { $0.utilization(in: configuration) != nil }
            .max {
                ($0.utilization(in: configuration) ?? 0)
                    < ($1.utilization(in: configuration) ?? 0)
            }
    }
}

struct ProviderStatus: Sendable {
    var snapshot: UsageSnapshot?
    var isRefreshing = false
    var errorMessage: String?

    var isStale: Bool {
        guard let fetchedAt = snapshot?.fetchedAt else { return false }
        return Date().timeIntervalSince(fetchedAt) > 24 * 60 * 60
    }
}
