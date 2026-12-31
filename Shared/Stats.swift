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

    /// Where the pace line's head start begins, 30 days before a period.
    static func headStart(before date: Date, calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: -30, to: date)!
    }

    /// The runs these periods are calculated from, including the previous line's head start.
    func needed(calendar: Calendar) -> Range<Date> {
        Self.headStart(before: previous.lowerBound, calendar: calendar)..<current.upperBound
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

        func head(before start: Date) -> [Run] {
            let from = Periods.headStart(before: start, calendar: calendar)
            return sorted.filter { $0.start >= from && $0.start < start }
        }
        // With no head start, a long span's pace line waits for a few runs.
        let firstPaceRun = span == .month ? 1 : 5
        self.current = Self.line(
            metric, runs: current, head: head(before: periods.current.lowerBound),
            from: periods.current.lowerBound, to: min(now, periods.current.upperBound),
            firstPaceRun: firstPaceRun)
        // With no runs to draw there is no previous line, not a flat one at zero.
        self.previous = previous.isEmpty ? [] : Self.shift(
            Self.line(metric, runs: previous, head: head(before: periods.previous.lowerBound),
                      from: periods.previous.lowerBound, to: periods.previous.upperBound,
                      firstPaceRun: firstPaceRun),
            span, periods, calendar)
    }

    /// Cumulative pace is noisy early on, so it starts with the runs of the 30 days before,
    /// which fade out as this period adds miles and are gone by its last run.
    private static func headStartLine(runs: [Run], head: Totals, from start: Date, to end: Date) -> [LinePoint] {
        var totals = Totals([])
        let all = Totals(runs)
        guard let pace = head.value(.pace), let headline = all.value(.pace) else { return [] }
        let fade = min(head.paceMiles, all.paceMiles)
        var points = [LinePoint(date: start, value: pace)]
        func add(_ date: Date, _ value: Double) {
            if points.last?.date == date { points.removeLast() }
            points.append(LinePoint(date: date, value: value))
        }
        for run in runs where run.miles > 0 {
            totals.add(run)
            let miles = head.paceMiles * max(0, 1 - totals.paceMiles / fade)
            add(run.start, (totals.paceSeconds + miles * pace) / (totals.paceMiles + miles))
        }
        add(end, headline)
        return points
    }

    private static func line(
        _ metric: Metric, runs: [Run], head: [Run], from start: Date, to end: Date, firstPaceRun: Int
    ) -> [LinePoint] {
        let head = Totals(head)
        if metric == .pace, head.paceMiles > 0 {
            return headStartLine(runs: runs, head: head, from: start, to: end)
        }
        var points: [LinePoint] = []
        func add(_ date: Date, _ value: Double) {
            if points.last?.date == date { points.removeLast() }
            points.append(LinePoint(date: date, value: value))
        }

        var totals = Totals([])
        var skipped = 0
        if metric == .pace {
            // With too few runs to skip any, the line starts at the first.
            if runs.count(where: { $0.miles > 0 }) >= firstPaceRun { skipped = firstPaceRun - 1 }
        } else {
            add(start, 0)
        }
        for run in runs where metric != .pace || run.miles > 0 {
            totals.add(run)
            if skipped > 0 {
                skipped -= 1
            } else if let value = totals.value(metric) {
                add(run.start, value)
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
