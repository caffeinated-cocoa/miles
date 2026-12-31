import Foundation

/// The average pace of one month, or of seven days when the span is a month, beside the period before.
struct PaceBar: Equatable, Identifiable {
    let dates: Range<Date>
    /// Seconds per mile, or nil with no runs.
    let value: Double?
    let previous: Double?

    var id: Date { dates.lowerBound }

    static func bars(
        _ span: Span, runs: [Run], now: Date, calendar: Calendar, in period: Date? = nil
    ) -> [PaceBar] {
        let periods = Periods(span, now: now, calendar: calendar, in: period)
        let (current, previous) = (periods.current, periods.previous)

        var edges = [current.lowerBound]
        while let last = edges.last, last < current.upperBound {
            let next = span == .month
                ? calendar.date(byAdding: .day, value: 7, to: last)!
                : calendar.dateInterval(of: .month, for: last)!.end
            edges.append(min(next, current.upperBound))
        }

        /// The same point in the previous period.
        func before(_ date: Date) -> Date {
            if date == current.lowerBound { return previous.lowerBound }
            if date == current.upperBound { return previous.upperBound }
            guard span == .month else { return calendar.date(byAdding: .year, value: -1, to: date)! }
            let days = calendar.dateComponents([.day], from: current.lowerBound, to: date).day!
            return min(calendar.date(byAdding: .day, value: days, to: previous.lowerBound)!, previous.upperBound)
        }

        func pace(_ dates: Range<Date>) -> Double? {
            let timed = runs.filter { $0.miles > 0 && $0.start <= now && dates.contains($0.start) }
            guard !timed.isEmpty else { return nil }
            return timed.reduce(0) { $0 + $1.seconds } / timed.reduce(0) { $0 + $1.miles }
        }

        return zip(edges, edges.dropFirst()).map { start, end in
            PaceBar(dates: start..<end, value: pace(start..<end), previous: pace(before(start)..<before(end)))
        }
    }
}
