import SwiftUI

struct ProviderCardView: View {
    let configuration: ProviderConfiguration
    let status: ProviderStatus
    let refresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(configuration.id.displayName, systemImage: configuration.id.systemImage)
                    .font(.headline)
                Spacer()
                if status.isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button(action: refresh) {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.plain)
                }
            }

            if let snapshot = status.snapshot {
                ForEach(snapshot.metrics) { metric in
                    MetricRow(
                        metric: metric,
                        configuration: configuration,
                        snapshot: snapshot
                    )
                }

                HStack {
                    Label(
                        "Resets \(snapshot.periodEnd.formatted(.relative(presentation: .named)))",
                        systemImage: "calendar.badge.clock"
                    )
                    Spacer()
                    Text(snapshot.fetchedAt, style: .relative)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            } else if let error = status.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("No usage data yet.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            if let error = status.errorMessage, status.snapshot != nil {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct MetricRow: View {
    let metric: UsageMetric
    let configuration: ProviderConfiguration
    let snapshot: UsageSnapshot

    private var quota: Double? {
        metric.quota(in: configuration)
    }

    private var utilization: Double? {
        metric.utilization(in: configuration)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(metric.label)
                Spacer()
                if let quota {
                    Text("\(metric.unit.formatted(metric.value)) / \(metric.unit.formatted(quota))")
                        .monospacedDigit()
                } else {
                    Text(metric.unit.formatted(metric.value))
                        .monospacedDigit()
                }
            }
            .font(.callout)

            if let utilization {
                ProgressView(value: min(utilization, 1))
                    .tint(color(for: utilization))
                HStack {
                    Text("\(Int(utilization * 100))% used")
                    Spacer()
                    if let forecast = forecastText {
                        Text(forecast)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    private var forecastText: String? {
        guard let quota else { return nil }
        let cycle = BillingCycle(start: snapshot.periodStart, end: snapshot.periodEnd)
        guard let date = cycle.projectedExhaustionDate(
            used: metric.value,
            quota: quota,
            now: snapshot.fetchedAt
        ) else {
            return nil
        }
        if date >= snapshot.periodEnd {
            return "On pace"
        }
        if date <= snapshot.fetchedAt {
            return "Quota reached"
        }
        return "Runs out \(date.formatted(.relative(presentation: .named)))"
    }

    private func color(for utilization: Double) -> Color {
        switch utilization {
        case 0.9...: .red
        case 0.75...: .orange
        default: .accentColor
        }
    }
}
