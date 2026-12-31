import Foundation

/// The dates a span covers. Both ranges include their start and exclude their end.
struct Periods: Equatable {
    let current: Range<Date>
    let previous: Range<Date>
    /// Previous runs up to here are what the headline is compared with.
    let cutoff: Date

    /// `period` is any date in an earlier year or month. Nil, or a date in the current one,
    /// means the current period. Past 12 months always ends today.
    init(_ span: Span, now: Date, calendar: Calendar, in period: Date? = nil) {
        func add(_ component: Calendar.Component, _ value: Int, to date: Date) -> Date {
            calendar.date(byAdding: component, value: value, to: date)!
        }

        switch span {
        case .year, .month:
            let unit: Calendar.Component = span == .year ? .year : .month
            let shown = calendar.dateInterval(of: unit, for: period ?? now)!
            // An earlier period is complete, and is compared with all of the one before it.
            let complete = shown.end <= now
            let interval = complete ? shown : calendar.dateInterval(of: unit, for: now)!
            let previousStart = calendar.dateInterval(of: unit, for: add(unit, -1, to: interval.start))!.start
            current = interval.start..<interval.end
            previous = previousStart..<interval.start
            if complete {
                cutoff = interval.start
            } else if span == .year {
                cutoff = add(.year, -1, to: now)
            } else {
                // The same day and time last month, or that month's end if it is too short.
                var parts = calendar.dateComponents([.day, .hour, .minute, .second, .nanosecond], from: now)
                let month = calendar.dateComponents([.era, .year, .month], from: previousStart)
                (parts.era, parts.year, parts.month) = (month.era, month.year, month.month)
                let days = calendar.range(of: .day, in: .month, for: previousStart)!.count
                cutoff = parts.day! > days ? interval.start : min(calendar.date(from: parts)!, interval.start)
            }
        case .past12:
            let tomorrow = calendar.startOfDay(for: add(.day, 1, to: calendar.startOfDay(for: now)))
            let start = add(.year, -1, to: tomorrow)
            current = start..<tomorrow
            previous = add(.year, -2, to: tomorrow)..<start
            cutoff = add(.year, -1, to: now)
        }
    }

    /// The start of every year or month from the oldest run to now, newest first.
    static func available(_ span: Span, oldest: Date?, now: Date, calendar: Calendar) -> [Date] {
        guard span != .past12 else { return [] }
        let unit: Calendar.Component = span == .year ? .year : .month
        let first = calendar.dateInterval(of: unit, for: min(oldest ?? now, now))!.start
        var starts = [calendar.dateInterval(of: unit, for: now)!.start]
        while starts[starts.count - 1] > first {
            let before = calendar.date(byAdding: unit, value: -1, to: starts[starts.count - 1])!
            starts.append(calendar.dateInterval(of: unit, for: before)!.start)
        }
        return starts
    }

    /// The runs these periods are calculated from.
    func needed(calendar: Calendar) -> Range<Date> {
        previous.lowerBound..<current.upperBound
    }

    /// The oldest date any span needs for its current period.
    static func earliestStart(now: Date, calendar: Calendar) -> Date {
        Span.allCases.map { Periods($0, now: now, calendar: calendar).needed(calendar: calendar).lowerBound }.min()!
    }
}

struct LinePoint: Equatable {
    let date: Date
    let value: Double
}

/// One metric over one span: the headline, its change and both chart lines.
struct Stat: Equatable {
    /// Miles, feet or seconds per mile.
    let value: Double?
    /// A fraction, positive when better.
    let change: Double?
    let current: [LinePoint]
    /// Shifted onto the current period's dates.
    let previous: [LinePoint]

    init(_ metric: Metric, _ span: Span, runs: [Run], now: Date, calendar: Calendar, in period: Date? = nil) {
        let periods = Periods(span, now: now, calendar: calendar, in: period)
        let sorted = runs.sorted { $0.start < $1.start }
        let current = sorted.filter { periods.current.contains($0.start) && $0.start <= now }
        let previous = sorted.filter { periods.previous.contains($0.start) }

        value = Totals(current).value(metric)
        let before = Totals(previous.filter { $0.start <= periods.cutoff }).value(metric)
        if let value, let before, value > 0, before > 0 {
            change = (metric == .pace ? before - value : value - before) / before
        } else {
            change = nil
        }

        // The days of opening runs that steady the pace line.
        let days = span == .month ? 7 : 30
        self.current = Self.line(
            metric, runs: current, from: periods.current.lowerBound, to: min(now, periods.current.upperBound),
            openingDays: days, calendar)
        // With no runs to draw there is no previous line, not a flat one at zero.
        self.previous = previous.isEmpty ? [] : Self.shift(
            Self.line(metric, runs: previous, from: periods.previous.lowerBound, to: periods.previous.upperBound,
                      openingDays: days, calendar),
            span, periods, calendar)
    }

    /// Running totals, ending on the headline. Cumulative pace is noisy early on, so the pace line is
    /// steadied by the pace of its opening runs, which counts for less as miles are added and is gone
    /// once there are as many as they had. Only the widget draws pace this way. The app has `PaceBar`.
    private static func line(
        _ metric: Metric, runs: [Run], from start: Date, to end: Date, openingDays: Int, _ calendar: Calendar
    ) -> [LinePoint] {
        var points: [LinePoint] = []
        func add(_ date: Date, _ value: Double) {
            if points.last?.date == date { points.removeLast() }
            points.append(LinePoint(date: date, value: value))
        }

        var totals = Totals([])
        if metric == .pace {
            let timed = runs.filter { $0.miles > 0 }
            guard let first = timed.first else { return [] }
            func opening(after date: Date) -> Date {
                calendar.date(byAdding: .day, value: openingDays, to: date)!
            }
            let steady = Totals(timed.filter { $0.start < opening(after: first.start) })
            let pace = steady.paceSeconds / steady.paceMiles
            // A late first run has no line before it.
            if first.start < opening(after: start) { add(start, pace) }
            for run in timed {
                totals.add(run)
                let miles = max(0, steady.paceMiles - totals.paceMiles)
                add(run.start, (totals.paceSeconds + miles * pace) / (totals.paceMiles + miles))
            }
        } else {
            add(start, 0)
            for run in runs {
                totals.add(run)
                if let value = totals.value(metric) { add(run.start, value) }
            }
        }
        if let value = totals.value(metric) { add(end, value) }
        return points
    }

    /// Moves previous dates forward one period, never past the axis end or backwards.
    private static func shift(_ points: [LinePoint], _ span: Span, _ periods: Periods, _ calendar: Calendar) -> [LinePoint] {
        var shifted: [LinePoint] = []
        for point in points {
            var date: Date
            if point.date == periods.previous.lowerBound {
                date = periods.current.lowerBound
            } else if span == .month {
                date = sameDay(as: point.date, in: periods, calendar)
            } else if point.date == periods.previous.upperBound {
                date = periods.current.upperBound
            } else {
                date = calendar.date(byAdding: .year, value: 1, to: point.date)!
            }
            date = min(max(date, periods.current.lowerBound), periods.current.upperBound)
            // Feb 29 lands on Feb 28, which can be earlier than a Feb 28 run's time.
            if let last = shifted.last?.date, date <= last {
                date = last
                shifted.removeLast()
            }
            shifted.append(LinePoint(date: date, value: point.value))
        }
        return shifted
    }

    /// The same day of the month and time of day in the current month, or its end if there is no such day.
    private static func sameDay(as date: Date, in periods: Periods, _ calendar: Calendar) -> Date {
        var parts = calendar.dateComponents([.day, .hour, .minute, .second, .nanosecond], from: date)
        if date == periods.previous.upperBound {
            parts.day = calendar.range(of: .day, in: .month, for: periods.previous.lowerBound)!.count + 1
        }
        let start = periods.current.lowerBound
        guard parts.day! <= calendar.range(of: .day, in: .month, for: start)!.count else {
            return periods.current.upperBound
        }
        let month = calendar.dateComponents([.era, .year, .month], from: start)
        (parts.era, parts.year, parts.month) = (month.era, month.year, month.month)
        return calendar.date(from: parts)!
    }
}

private struct Totals {
    var miles = 0.0
    var feet = 0.0
    var paceMiles = 0.0
    var paceSeconds = 0.0

    init(_ runs: [Run]) {
        runs.forEach { add($0) }
    }

    mutating func add(_ run: Run) {
        miles += run.miles
        feet += run.feet
        if run.miles > 0 {
            paceMiles += run.miles
            paceSeconds += run.seconds
        }
    }

    func value(_ metric: Metric) -> Double? {
        switch metric {
        case .distance: miles
        case .elevation: feet
        case .pace: paceMiles > 0 ? paceSeconds / paceMiles : nil
        }
    }
}
