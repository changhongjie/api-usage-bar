import Foundation

struct ExaProvider: UsageProvider {
    let id = ProviderID.exa
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchUsage(
        configuration: ProviderConfiguration,
        apiKey: String,
        cycle: BillingCycle
    ) async throws -> UsageSnapshot {
        guard let apiKeyID = configuration.fields["apiKeyID"], !apiKeyID.isEmpty else {
            throw ProviderError.missingField("API key ID")
        }

        var components = URLComponents(
            string: "https://admin-api.exa.ai/team-management/api-keys/\(apiKeyID)/usage"
        )!
        components.queryItems = [
            URLQueryItem(name: "start_date", value: cycle.start.ISO8601Format()),
            URLQueryItem(name: "end_date", value: Date().ISO8601Format())
        ]

        var request = URLRequest(url: components.url!)
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.timeoutInterval = 20

        let (data, response) = try await session.data(for: request)
        try HTTPResponseValidator.validate(response: response, data: data)
        let payload = try JSONDecoder().decode(ExaUsageResponse.self, from: data)
        let operations = payload.costBreakdown.reduce(0) { $0 + $1.quantity }

        return UsageSnapshot(
            providerID: id,
            fetchedAt: Date(),
            periodStart: cycle.start,
            periodEnd: cycle.end,
            metrics: [
                UsageMetric(
                    id: "costUSD",
                    label: "Spend",
                    value: payload.totalCostUSD,
                    unit: .usd
                ),
                UsageMetric(
                    id: "operations",
                    label: "Operations",
                    value: operations,
                    unit: .count
                )
            ]
        )
    }
}

private struct ExaUsageResponse: Decodable {
    let totalCostUSD: Double
    let costBreakdown: [CostItem]

    enum CodingKeys: String, CodingKey {
        case totalCostUSD = "total_cost_usd"
        case costBreakdown = "cost_breakdown"
    }

    struct CostItem: Decodable {
        let quantity: Double
    }
}
