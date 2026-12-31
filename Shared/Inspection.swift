import Foundation

/// What dragging on a chart shows. It comes from the runs, never from the drawn line.
enum Inspection {
    /// The start of the day at `date`, kept within the period and no later than today.
    static func day(at date: Date, _ span: Span, now: Date, calendar: Calendar, in period: Date? = nil) -> Date {
        let range = Periods(span, now: now, calendar: calendar, in: period).current
        // The period's end belongs to the next one.
        let last = min(now, range.upperBound.addingTimeInterval(-1))
        return calendar.startOfDay(for: max(min(date, last), range.lowerBound))
    }

    /// The period-to-date value through the end of `day`, or through `now` for today.
    static func value(
        _ metric: Metric, _ span: Span, runs: [Run], day: Date, now: Date, calendar: Calendar,
        in period: Date? = nil
    ) -> Double? {
        let next = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: day))!
        // Runs that start by the end of the day, as seen from then.
        let through = runs.filter { $0.start < next }
        return Stat(metric, span, runs: through, now: now, calendar: calendar, in: period).value
    }
}
