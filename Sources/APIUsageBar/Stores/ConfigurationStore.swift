import Foundation

struct ConfigurationStore {
    private let defaults = UserDefaults.standard
    private let configurationKey = "appConfiguration"
    private let snapshotsKey = "usageSnapshots"

    func loadConfiguration() -> AppConfiguration {
        guard let data = defaults.data(forKey: configurationKey),
              let value = try? JSONDecoder().decode(AppConfiguration.self, from: data)
        else {
            return .defaultValue
        }
        return mergedWithDefaults(value)
    }

    func saveConfiguration(_ configuration: AppConfiguration) {
        if let data = try? JSONEncoder().encode(configuration) {
            defaults.set(data, forKey: configurationKey)
        }
    }

    func loadSnapshots() -> [ProviderID: UsageSnapshot] {
        guard let data = defaults.data(forKey: snapshotsKey),
              let values = try? JSONDecoder().decode([UsageSnapshot].self, from: data)
        else {
            return [:]
        }
        return Dictionary(uniqueKeysWithValues: values.map { ($0.providerID, $0) })
    }

    func saveSnapshots(_ snapshots: [ProviderID: UsageSnapshot]) {
        if let data = try? JSONEncoder().encode(Array(snapshots.values)) {
            defaults.set(data, forKey: snapshotsKey)
        }
    }

    private func mergedWithDefaults(_ saved: AppConfiguration) -> AppConfiguration {
        var result = saved
        for providerID in ProviderID.allCases where !result.providers.contains(where: { $0.id == providerID }) {
            result.providers.append(.defaults(for: providerID))
        }
        return result
    }
}
