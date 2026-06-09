import Foundation

enum CheckError: Error, CustomStringConvertible {
    case failed(String)

    var description: String {
        switch self {
        case .failed(let message): message
        }
    }
}

@main
struct ModelChecks {
    static func main() throws {
        try checkCalendarMonthCycle()
        try checkConfiguredResetDay()
        try checkForecast()
        try checkMostConstrainedMetric()
        print("Model checks passed.")
    }

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private static func checkCalendarMonthCycle() throws {
        let now = calendar.date(
            from: DateComponents(year: 2026, month: 6, day: 9)
        )!
        let cycle = BillingCycle.containing(now, resetDay: 1, calendar: calendar)
        let expectedStart = calendar.date(
            from: DateComponents(year: 2026, month: 6, day: 1)
        )
        let expectedEnd = calendar.date(
            from: DateComponents(year: 2026, month: 7, day: 1)
        )
        try require(cycle.start == expectedStart, "Calendar cycle start is incorrect.")
        try require(cycle.end == expectedEnd, "Calendar cycle end is incorrect.")
    }

    private static func checkConfiguredResetDay() throws {
        let now = calendar.date(
            from: DateComponents(year: 2026, month: 6, day: 4)
        )!
        let cycle = BillingCycle.containing(now, resetDay: 15, calendar: calendar)
        let expectedStart = calendar.date(
            from: DateComponents(year: 2026, month: 5, day: 15)
        )
        try require(cycle.start == expectedStart, "Custom reset-day cycle is incorrect.")
    }

    private static func checkForecast() throws {
        let start = calendar.date(
            from: DateComponents(year: 2026, month: 6, day: 1)
        )!
        let end = calendar.date(
            from: DateComponents(year: 2026, month: 7, day: 1)
        )!
        let now = calendar.date(
            from: DateComponents(year: 2026, month: 6, day: 6)
        )!
        let expected = calendar.date(
            from: DateComponents(year: 2026, month: 6, day: 11)
        )
        let forecast = BillingCycle(start: start, end: end)
            .projectedExhaustionDate(used: 500, quota: 1_000, now: now)
        try require(forecast == expected, "Linear usage forecast is incorrect.")
    }

    private static func checkMostConstrainedMetric() throws {
        let configuration = ProviderConfiguration(
            id: .browserbase,
            isEnabled: true,
            refreshIntervalHours: 6,
            resetDay: 1,
            quotas: ["browserMinutes": 60, "proxyBytes": 1_000],
            fields: [:]
        )
        let snapshot = UsageSnapshot(
            providerID: .browserbase,
            fetchedAt: Date(),
            periodStart: Date(),
            periodEnd: Date().addingTimeInterval(1_000),
            metrics: [
                UsageMetric(
                    id: "browserMinutes",
                    label: "Browser time",
                    value: 30,
                    unit: .minutes
                ),
                UsageMetric(
                    id: "proxyBytes",
                    label: "Proxy data",
                    value: 900,
                    unit: .bytes
                )
            ]
        )
        let metric = snapshot.mostConstrainedMetric(configuration: configuration)
        try require(metric?.id == "proxyBytes", "Most constrained metric is incorrect.")
    }

    private static func require(_ condition: Bool, _ message: String) throws {
        guard condition else { throw CheckError.failed(message) }
    }
}
