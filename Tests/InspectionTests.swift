import Foundation
import Testing

struct InspectionTests {
    let now = date(2026, 6, 15)
    let runs = [
        run(date(2025, 12, 31, 7), 9, 90, 5400),
        run(date(2026, 1, 1, 0), 2, 20, 1200),
        run(date(2026, 1, 10, 23, 59, 59), 3, 30, 1500),
        run(date(2026, 3, 3), 5, 50, 2500),
        run(date(2026, 6, 15, 8), 10, 100, 6000),
        // Later today, so not yet.
        run(date(2026, 6, 15, 18), 7, 70, 4200),
    ]

    func value(_ metric: Metric, _ day: Date, _ span: Span = .year) -> Double? {
        Inspection.value(metric, span, runs: runs, day: day, now: now, calendar: la)
    }

    @Test func onARunDayAndBetweenRuns() {
        #expect(value(.distance, date(2026, 1, 10, 0)) == 5)
        #expect(value(.distance, date(2026, 1, 9, 0)) == 2)
        #expect(value(.distance, date(2026, 2, 14, 0)) == 5)
        #expect(value(.elevation, date(2026, 3, 3, 0)) == 100)
        // 5200 s over 10 mi.
        #expect(value(.pace, date(2026, 3, 3, 0)) == 520)
    }

    @Test func firstDayAndBeforeTheFirstRun() {
        #expect(value(.distance, date(2026, 1, 1, 0)) == 2)
        #expect(value(.pace, date(2026, 1, 1, 0)) == 600)
        #expect(value(.distance, date(2026, 6, 1, 0), .month) == 0)
        #expect(value(.pace, date(2026, 6, 14, 0), .month) == nil)
    }

    @Test(arguments: Span.allCases, Metric.allCases) func todayMatchesTheHeadline(span: Span, metric: Metric) {
        #expect(value(metric, date(2026, 6, 15, 0), span) == stat(metric, span, runs, now).value)
    }

    @Test func firstAndLastDays() {
        #expect(value(.distance, date(2025, 6, 16, 0), .past12) == 0)
        #expect(value(.distance, date(2025, 12, 31, 0), .past12) == 9)
        #expect(value(.distance, date(2026, 6, 15, 0), .past12) == 29)
        // The last day of a finished year, seen from New Year's Eve.
        let last = Inspection.value(.distance, .year, runs: runs, day: date(2026, 12, 31, 0),
                                    now: date(2026, 12, 31, 23), calendar: la)
        #expect(last == 27)
    }

    @Test(arguments: [(3, 8), (11, 1)]) func daylightSaving(month: Int, day: Int) {
        let runs = [run(date(2026, month, day, 0, 30), 1), run(date(2026, month, day, 23, 30), 2),
                    run(date(2026, month, day + 1, 0), 4)]
        let now = date(2026, month, day + 5)
        func miles(_ day: Date) -> Double? {
            Inspection.value(.distance, .month, runs: runs, day: day, now: now, calendar: la)
        }
        #expect(miles(date(2026, month, day, 0)) == 3)
        #expect(miles(date(2026, month, day + 1, 0)) == 7)
        // Nov 1 has no earlier day in its month, so this stays within March.
        if month == 3 { #expect(miles(date(2026, 3, 7, 0)) == 0) }
        // Late on the short or long day is still that day.
        #expect(Inspection.day(at: date(2026, month, day, 23, 59), .month, now: now, calendar: la)
            == date(2026, month, day, 0))
    }

    @Test func snapsToDaysAndStopsAtToday() {
        func day(_ date: Date, _ span: Span = .year) -> Date {
            Inspection.day(at: date, span, now: now, calendar: la)
        }
        #expect(day(date(2026, 3, 3, 17)) == date(2026, 3, 3, 0))
        #expect(day(date(2026, 9, 1)) == date(2026, 6, 15, 0))
        #expect(day(date(2027, 1, 1)) == date(2026, 6, 15, 0))
        #expect(day(date(2025, 12, 30)) == date(2026, 1, 1, 0))
        #expect(day(date(2026, 6, 30), .month) == date(2026, 6, 15, 0))
        #expect(day(date(2025, 6, 1), .past12) == date(2025, 6, 16, 0))
    }

    @Test func dayLabels() {
        #expect(Format.day(date(2026, 6, 15, 0), now: now, calendar: la) == "Jun 15")
        #expect(Format.day(date(2025, 6, 15, 0), now: now, calendar: la) == "Jun 15, 2025")
    }
}
