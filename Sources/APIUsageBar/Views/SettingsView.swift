import SwiftUI

struct SettingsView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        TabView {
            ProvidersSettingsView(appState: appState)
                .tabItem {
                    Label("Providers", systemImage: "square.stack.3d.up")
                }

            NotificationsSettingsView(appState: appState)
                .tabItem {
                    Label("Notifications", systemImage: "bell")
                }
        }
        .frame(width: 560, height: 470)
        .scenePadding()
    }
}

private struct ProvidersSettingsView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        Form {
            ForEach(ProviderID.allCases) { providerID in
                ProviderSettingsSection(
                    appState: appState,
                    providerID: providerID
                )
            }
        }
        .formStyle(.grouped)
    }
}

private struct ProviderSettingsSection: View {
    @ObservedObject var appState: AppState
    let providerID: ProviderID

    @State private var apiKey = ""
    @State private var keychainError: String?

    private var configuration: ProviderConfiguration {
        appState.configuration.provider(providerID)
    }

    var body: some View {
        Section {
            Toggle(
                "Enable \(providerID.displayName)",
                isOn: providerBinding(\.isEnabled)
            )

            SecureField("API key", text: $apiKey)
                .onSubmit { saveAPIKey() }

            if providerID == .exa {
                TextField("Tracked API key ID", text: fieldBinding("apiKeyID"))
                LabeledContent("Monthly spend cap") {
                    QuantityField(
                        value: quotaBinding("costUSD"),
                        unit: "USD"
                    )
                }
                LabeledContent("Monthly operation cap") {
                    QuantityField(
                        value: quotaBinding("operations"),
                        unit: "operations"
                    )
                }
            } else {
                TextField("Project ID", text: fieldBinding("projectID"))
                LabeledContent("Browser-minute cap") {
                    QuantityField(
                        value: quotaBinding("browserMinutes"),
                        unit: "minutes"
                    )
                }
                LabeledContent("Proxy-data cap") {
                    QuantityField(
                        value: quotaBinding("proxyBytes"),
                        unit: "bytes",
                        fieldWidth: 130
                    )
                }
            }

            LabeledContent("Refresh interval") {
                QuantityField(
                    value: providerBinding(\.refreshIntervalHours),
                    unit: "hours",
                    fieldWidth: 70
                )
            }

            LabeledContent("Billing-cycle day") {
                Stepper(
                    value: providerBinding(\.resetDay),
                    in: 1...28
                ) {
                    Text("\(configuration.resetDay)")
                        .monospacedDigit()
                }
            }

            HStack {
                Button("Save API Key") {
                    saveAPIKey()
                }
                Button("Refresh Now") {
                    saveAPIKey()
                    Task { await appState.refresh(providerID) }
                }
                .disabled(!configuration.isEnabled)
                Spacer()
                if let keychainError {
                    Text(keychainError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        } header: {
            Label(providerID.displayName, systemImage: providerID.systemImage)
        } footer: {
            Text(footerText)
        }
        .onAppear {
            apiKey = appState.apiKey(for: providerID)
        }
    }

    private var footerText: String {
        switch providerID {
        case .exa:
            "Exa usage requires a team service API key and the ID of the API key being measured."
        case .browserbase:
            "Browserbase reports cumulative browser minutes and proxy bytes for a project."
        }
    }

    private func providerBinding<Value>(
        _ keyPath: WritableKeyPath<ProviderConfiguration, Value>
    ) -> Binding<Value> {
        Binding(
            get: { configuration[keyPath: keyPath] },
            set: { newValue in
                var updated = configuration
                updated[keyPath: keyPath] = newValue
                appState.updateProvider(updated)
            }
        )
    }

    private func fieldBinding(_ key: String) -> Binding<String> {
        Binding(
            get: { configuration.fields[key, default: ""] },
            set: { newValue in
                var updated = configuration
                updated.fields[key] = newValue
                appState.updateProvider(updated)
            }
        )
    }

    private func quotaBinding(_ key: String) -> Binding<Double> {
        Binding(
            get: { configuration.quotas[key, default: 0] },
            set: { newValue in
                var updated = configuration
                updated.quotas[key] = max(newValue, 0)
                appState.updateProvider(updated)
            }
        )
    }

    private func saveAPIKey() {
        do {
            try appState.setAPIKey(apiKey, for: providerID)
            keychainError = nil
        } catch {
            keychainError = error.localizedDescription
        }
    }
}

private struct QuantityField: View {
    @Binding var value: Double
    let unit: String
    var fieldWidth: CGFloat = 100

    var body: some View {
        HStack(spacing: 8) {
            TextField("", value: $value, format: .number)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: fieldWidth)
            Text(unit)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: true, vertical: false)
        }
    }
}

private struct NotificationsSettingsView: View {
    @ObservedObject var appState: AppState
    private let availableThresholds = [0.50, 0.75, 0.90, 1.0]

    private var settings: NotificationSettings {
        appState.configuration.notifications
    }

    var body: some View {
        Form {
            Section {
                Toggle("Enable usage notifications", isOn: enabledBinding)
                Toggle(
                    "Notify when forecast runs out before reset",
                    isOn: forecastBinding
                )
                .disabled(!settings.isEnabled)
            }

            Section("Usage thresholds") {
                ForEach(availableThresholds, id: \.self) { threshold in
                    Toggle(
                        "\(Int(threshold * 100))% used",
                        isOn: thresholdBinding(threshold)
                    )
                    .disabled(!settings.isEnabled)
                }
            }
        }
        .formStyle(.grouped)
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { settings.isEnabled },
            set: { value in
                var updated = settings
                updated.isEnabled = value
                appState.updateNotificationSettings(updated)
            }
        )
    }

    private var forecastBinding: Binding<Bool> {
        Binding(
            get: { settings.notifyProjectedExhaustion },
            set: { value in
                var updated = settings
                updated.notifyProjectedExhaustion = value
                appState.updateNotificationSettings(updated)
            }
        )
    }

    private func thresholdBinding(_ threshold: Double) -> Binding<Bool> {
        Binding(
            get: { settings.thresholds.contains(threshold) },
            set: { isSelected in
                var updated = settings
                if isSelected {
                    updated.thresholds.append(threshold)
                    updated.thresholds = Array(Set(updated.thresholds)).sorted()
                } else {
                    updated.thresholds.removeAll { $0 == threshold }
                }
                appState.updateNotificationSettings(updated)
            }
        )
    }
}
