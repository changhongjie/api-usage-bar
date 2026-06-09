import Foundation
import UserNotifications

actor NotificationService {
    private var deliveredKeys = Set<String>()

    func requestAuthorization() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])
    }

    func evaluate(
        snapshot: UsageSnapshot,
        configuration: ProviderConfiguration,
        settings: NotificationSettings,
        now: Date = Date()
    ) async {
        guard settings.isEnabled else { return }

        for metric in snapshot.metrics {
            guard let utilization = metric.utilization(in: configuration) else { continue }
            for threshold in settings.thresholds.sorted() where utilization >= threshold {
                let key = "\(snapshot.providerID.rawValue)-\(metric.id)-\(threshold)-\(snapshot.periodStart)"
                guard deliveredKeys.insert(key).inserted else { continue }
                await send(
                    title: "\(snapshot.providerID.displayName) usage",
                    body: "\(metric.label) reached \(Int(threshold * 100))% of its quota."
                )
            }

            guard settings.notifyProjectedExhaustion,
                  let quota = metric.quota(in: configuration)
            else { continue }
            let cycle = BillingCycle(start: snapshot.periodStart, end: snapshot.periodEnd)
            if let exhaustion = cycle.projectedExhaustionDate(
                used: metric.value,
                quota: quota,
                now: now
            ), exhaustion < snapshot.periodEnd, exhaustion > now {
                let key = "\(snapshot.providerID.rawValue)-\(metric.id)-forecast-\(snapshot.periodStart)"
                guard deliveredKeys.insert(key).inserted else { continue }
                await send(
                    title: "\(snapshot.providerID.displayName) forecast",
                    body: "\(metric.label) may run out \(exhaustion.formatted(date: .abbreviated, time: .shortened))."
                )
            }
        }
    }

    private func send(title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        try? await UNUserNotificationCenter.current().add(request)
    }
}
