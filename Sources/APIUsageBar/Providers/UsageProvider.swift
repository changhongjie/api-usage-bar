import Foundation

protocol UsageProvider: Sendable {
    var id: ProviderID { get }

    func fetchUsage(
        configuration: ProviderConfiguration,
        apiKey: String,
        cycle: BillingCycle
    ) async throws -> UsageSnapshot
}

enum ProviderError: LocalizedError {
    case missingField(String)
    case invalidResponse
    case requestFailed(Int, String)

    var errorDescription: String? {
        switch self {
        case .missingField(let field):
            "Missing \(field)."
        case .invalidResponse:
            "The provider returned an invalid response."
        case .requestFailed(let status, let message):
            "Request failed (\(status)): \(message)"
        }
    }
}
