import Foundation

struct BillingCycle: Equatable, Sendable {
    let start: Date
    let end: Date

    static func containing(
        _ date: Date,
        resetDay: Int,
        calendar: Calendar = .current
    ) -> BillingCycle {
        let safeDay = min(max(resetDay, 1), 28)
        let current = calendar.dateComponents([.year, .month, .day], from: date)
        let currentAnchor = calendar.date(
            from: DateComponents(year: current.year, month: current.month, day: safeDay)
        )!

        let start: Date
        if date >= currentAnchor {
            start = currentAnchor
        } else {
            start = calendar.date(byAdding: .month, value: -1, to: currentAnchor)!
        }
        let end = calendar.date(byAdding: .month, value: 1, to: start)!
        return BillingCycle(start: start, end: end)
    }

    func projectedExhaustionDate(
        used: Double,
        quota: Double,
        now: Date
    ) -> Date? {
        guard used > 0, quota > 0, now > start else { return nil }
        let elapsed = now.timeIntervalSince(start)
        let projectedInterval = elapsed * quota / used
        return start.addingTimeInterval(projectedInterval)
    }
}
