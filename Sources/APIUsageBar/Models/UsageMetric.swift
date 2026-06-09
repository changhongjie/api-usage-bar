import Foundation

enum UsageUnit: String, Codable, Sendable {
    case count
    case minutes
    case bytes
    case usd

    func formatted(_ value: Double) -> String {
        switch self {
        case .count:
            return value.formatted(.number.precision(.fractionLength(0)))
        case .minutes:
            return "\(value.formatted(.number.precision(.fractionLength(0)))) min"
        case .bytes:
            return ByteCountFormatter.string(
                fromByteCount: Int64(value),
                countStyle: .decimal
            )
        case .usd:
            return value.formatted(.currency(code: "USD"))
        }
    }
}

struct UsageMetric: Codable, Identifiable, Equatable, Sendable {
    let id: String
    let label: String
    let value: Double
    let unit: UsageUnit

    func quota(in configuration: ProviderConfiguration) -> Double? {
        configuration.quotas[id]
    }

    func utilization(in configuration: ProviderConfiguration) -> Double? {
        guard let quota = quota(in: configuration), quota > 0 else { return nil }
        return value / quota
    }
}
