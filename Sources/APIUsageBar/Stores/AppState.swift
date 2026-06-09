import Combine
import Foundation

@MainActor
final class AppState: ObservableObject {
    @Published var configuration: AppConfiguration
    @Published private(set) var statuses: [ProviderID: ProviderStatus]

    private let configurationStore: ConfigurationStore
    private let keychainStore: KeychainStore
    private let notificationService: NotificationService
    private let providers: [ProviderID: any UsageProvider]
    private var pollingTask: Task<Void, Never>?

    init(
        configurationStore: ConfigurationStore = ConfigurationStore(),
        keychainStore: KeychainStore = KeychainStore(),
        notificationService: NotificationService = NotificationService()
    ) {
        self.configurationStore = configurationStore
        self.keychainStore = keychainStore
        self.notificationService = notificationService
        configuration = configurationStore.loadConfiguration()
        statuses = configurationStore.loadSnapshots().mapValues {
            ProviderStatus(snapshot: $0)
        }
        providers = [
            .exa: ExaProvider(),
            .browserbase: BrowserbaseProvider()
        ]
    }

    var enabledConfigurations: [ProviderConfiguration] {
        configuration.providers.filter(\.isEnabled)
    }

    var mostConstrained: (
        provider: ProviderConfiguration,
        metric: UsageMetric,
        utilization: Double
    )? {
        enabledConfigurations.compactMap { provider in
            guard let metric = statuses[provider.id]?.snapshot?
                .mostConstrainedMetric(configuration: provider),
                  let utilization = metric.utilization(in: provider)
            else {
                return nil
            }
            return (provider, metric, utilization)
        }
        .max { $0.utilization < $1.utilization }
    }

    var menuBarTitle: String {
        guard let constrained = mostConstrained else { return "API" }
        return "\(constrained.provider.id.displayName) \(Int(constrained.utilization * 100))%"
    }

    func start() {
        guard pollingTask == nil else { return }
        pollingTask = Task { [weak self] in
            await self?.refreshDueProviders(force: false)
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                await self?.refreshDueProviders(force: false)
            }
        }
    }

    func stop() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    func refreshAll() async {
        await refreshDueProviders(force: true)
    }

    func refresh(_ providerID: ProviderID) async {
        guard let provider = providers[providerID] else { return }
        let configuration = configuration.provider(providerID)
        guard configuration.isEnabled else { return }

        var status = statuses[providerID] ?? ProviderStatus()
        guard !status.isRefreshing else { return }
        status.isRefreshing = true
        status.errorMessage = nil
        statuses[providerID] = status

        do {
            let apiKey = keychainStore.apiKey(for: providerID)
            guard !apiKey.isEmpty else {
                throw ProviderError.missingField("API key")
            }
            let cycle = BillingCycle.containing(Date(), resetDay: configuration.resetDay)
            let snapshot = try await provider.fetchUsage(
                configuration: configuration,
                apiKey: apiKey,
                cycle: cycle
            )
            statuses[providerID] = ProviderStatus(snapshot: snapshot)
            persistSnapshots()
            await notificationService.evaluate(
                snapshot: snapshot,
                configuration: configuration,
                settings: self.configuration.notifications
            )
        } catch {
            var failed = statuses[providerID] ?? ProviderStatus()
            failed.isRefreshing = false
            failed.errorMessage = error.localizedDescription
            statuses[providerID] = failed
        }
    }

    func updateProvider(_ value: ProviderConfiguration) {
        if let index = configuration.providers.firstIndex(where: { $0.id == value.id }) {
            configuration.providers[index] = value
        } else {
            configuration.providers.append(value)
        }
        persistConfiguration()
    }

    func updateNotificationSettings(_ value: NotificationSettings) {
        configuration.notifications = value
        persistConfiguration()
        if value.isEnabled {
            Task { await notificationService.requestAuthorization() }
        }
    }

    func apiKey(for providerID: ProviderID) -> String {
        keychainStore.apiKey(for: providerID)
    }

    func setAPIKey(_ value: String, for providerID: ProviderID) throws {
        try keychainStore.setAPIKey(value, for: providerID)
    }

    private func refreshDueProviders(force: Bool) async {
        for provider in enabledConfigurations {
            let lastFetch = statuses[provider.id]?.snapshot?.fetchedAt
            let interval = provider.refreshIntervalHours * 60 * 60
            let isDue = lastFetch.map { Date().timeIntervalSince($0) >= interval } ?? true
            if force || isDue {
                await refresh(provider.id)
            }
        }
    }

    private func persistConfiguration() {
        configurationStore.saveConfiguration(configuration)
    }

    private func persistSnapshots() {
        let snapshots = statuses.compactMapValues(\.snapshot)
        configurationStore.saveSnapshots(snapshots)
    }
}
