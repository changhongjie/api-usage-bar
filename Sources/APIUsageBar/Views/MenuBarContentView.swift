import AppKit
import SwiftUI

struct MenuBarContentView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if appState.enabledConfigurations.isEmpty {
                ContentUnavailableView {
                    Label("No providers", systemImage: "chart.bar")
                } description: {
                    Text("Enable Exa or Browserbase in Settings.")
                } actions: {
                    SettingsLink {
                        Text("Open Settings")
                    }
                }
                .frame(height: 220)
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(appState.enabledConfigurations) { configuration in
                            ProviderCardView(
                                configuration: configuration,
                                status: appState.statuses[configuration.id] ?? ProviderStatus(),
                                refresh: {
                                    Task { await appState.refresh(configuration.id) }
                                }
                            )
                        }
                    }
                    .padding(12)
                }
                .frame(minHeight: 220, maxHeight: 430)
            }

            Divider()
            footer
        }
        .frame(width: 370)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("API Usage")
                    .font(.headline)
                if !appState.enabledConfigurations.isEmpty {
                    Text("\(appState.enabledConfigurations.count) providers monitored")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Waiting for usage data")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button {
                Task { await appState.refreshAll() }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.plain)
            .help("Refresh all providers")
        }
        .padding(12)
    }

    private var footer: some View {
        HStack {
            SettingsLink {
                Label("Settings", systemImage: "gear")
            }
            .buttonStyle(.plain)
            Spacer()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
    }
}
