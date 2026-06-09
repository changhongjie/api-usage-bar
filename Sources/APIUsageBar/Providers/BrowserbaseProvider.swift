import Foundation

struct BrowserbaseProvider: UsageProvider {
    let id = ProviderID.browserbase
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchUsage(
        configuration: ProviderConfiguration,
        apiKey: String,
        cycle: BillingCycle
    ) async throws -> UsageSnapshot {
        guard let projectID = configuration.fields["projectID"], !projectID.isEmpty else {
            throw ProviderError.missingField("project ID")
        }

        let url = URL(string: "https://api.browserbase.com/v1/projects/\(projectID)/usage")!
        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "X-BB-API-Key")
        request.timeoutInterval = 20

        let (data, response) = try await session.data(for: request)
        try HTTPResponseValidator.validate(response: response, data: data)
        let payload = try JSONDecoder().decode(BrowserbaseUsageResponse.self, from: data)

        return UsageSnapshot(
            providerID: id,
            fetchedAt: Date(),
            periodStart: cycle.start,
            periodEnd: cycle.end,
            metrics: [
                UsageMetric(
                    id: "browserMinutes",
                    label: "Browser time",
                    value: Double(payload.browserMinutes),
                    unit: .minutes
                ),
                UsageMetric(
                    id: "proxyBytes",
                    label: "Proxy data",
                    value: Double(payload.proxyBytes),
                    unit: .bytes
                )
            ]
        )
    }
}

private struct BrowserbaseUsageResponse: Decodable {
    let browserMinutes: Int64
    let proxyBytes: Int64
}
