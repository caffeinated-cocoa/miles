import Foundation
import Testing

func calendar(_ zone: String = "America/Los_Angeles") -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: zone)!
    return calendar
}

let la = calendar()

func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0, _ second: Int = 0,
          in cal: Calendar = la) -> Date {
    cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
}

func run(_ start: Date, _ miles: Double = 1, _ feet: Double = 10, _ seconds: Double = 600) -> Run {
    Run(start: start, miles: miles, feet: feet, seconds: seconds)
}

func stat(_ metric: Metric, _ span: Span, _ runs: [Run], _ now: Date, _ cal: Calendar = la) -> Stat {
    Stat(metric, span, runs: runs, now: now, calendar: cal)
}

func close(_ a: Double?, _ b: Double, _ tolerance: Double = 1e-9) -> Bool {
    guard let a else { return false }
    return abs(a - b) < tolerance
}

/// The plan's required fixture.
struct FixtureTests {
    let now = date(2026, 6, 15)
    let runs = [
        run(date(2025, 2, 1), 4, 200, 2400),
        run(date(2025, 6, 10), 8, 300, 4320),
        run(date(2025, 6, 15, 18), 6, 100, 3600),
        run(date(2025, 12, 1), 10, 400, 5400),
        run(date(2026, 1, 10), 5, 100, 2700),
        run(date(2026, 3, 3), 10, 500, 5000),
    ]

    @Test func year() {
        let distance = stat(.distance, .year, runs, now)
        #expect(distance.value == 15)
        #expect(close(distance.change, 0.25))
        let elevation = stat(.elevation, .year, runs, now)
        #expect(elevation.value == 600)
        #expect(close(elevation.change, 0.2))
        let pace = stat(.pace, .year, runs, now)
        // 7700 s / 15 mi, against 6720 s / 12 mi = 560.
        #expect(close(pace.value, 7700.0 / 15))
        #expect(Format.value(pace.value, .pace) == "8'33\"/mi")
        #expect(close(pace.change, 1.0 / 12))
        #expect(distance.previous.last == LinePoint(date: date(2027, 1, 1, 0), value: 28))
    }

    @Test func past12() {
        let distance = stat(.distance, .past12, runs, now)
        #expect(distance.value == 25)
        #expect(close(distance.change, 13.0 / 12))
        let elevation = stat(.elevation, .past12, runs, now)
        #expect(elevation.value == 1000)
        #expect(close(elevation.change, 1))
        let pace = stat(.pace, .past12, runs, now)
        #expect(close(pace.value, 524))
        #expect(Format.value(pace.value, .pace) == "8'44\"/mi")
        #expect(close(pace.change, 36.0 / 560))
        #expect(distance.previous.last == LinePoint(date: date(2026, 6, 16, 0), value: 18))
    }

    @Test func yearLines() {
        let distance = stat(.distance, .year, runs, now)
        #expect(distance.current == [
            LinePoint(date: date(2026, 1, 1, 0), value: 0),
            LinePoint(date: date(2026, 1, 10), value: 5),
            LinePoint(date: date(2026, 3, 3), value: 15),
            LinePoint(date: now, value: 15),
        ])
        #expect(distance.previous == [
            LinePoint(date: date(2026, 1, 1, 0), value: 0),
            LinePoint(date: date(2026, 2, 1), value: 4),
            LinePoint(date: date(2026, 6, 10), value: 12),
            LinePoint(date: date(2026, 6, 15, 18), value: 18),
            LinePoint(date: date(2026, 12, 1), value: 28),
            LinePoint(date: date(2027, 1, 1, 0), value: 28),
        ])
        let pace = stat(.pace, .year, runs, now)
        #expect(pace.current.map(\.date) == [date(2026, 1, 10), date(2026, 3, 3), now])
        #expect(pace.current.first?.value == 540)
        #expect(pace.current.last?.value == pace.value)
    }
}

struct PeriodTests {
    @Test func boundaries() {
        let year = Periods(.year, now: date(2026, 6, 15), calendar: la)
        #expect(year.current == date(2026, 1, 1, 0)..<date(2027, 1, 1, 0))
        #expect(year.previous == date(2025, 1, 1, 0)..<date(2026, 1, 1, 0))
        #expect(year.cutoff == date(2025, 6, 15))
        let month = Periods(.month, now: date(2026, 6, 15, 9, 30), calendar: la)
        #expect(month.current == date(2026, 6, 1, 0)..<date(2026, 7, 1, 0))
        #expect(month.previous == date(2026, 5, 1, 0)..<date(2026, 6, 1, 0))
        #expect(month.cutoff == date(2026, 5, 15, 9, 30))
        let past = Periods(.past12, now: date(2026, 6, 15), calendar: la)
        #expect(past.current == date(2025, 6, 16, 0)..<date(2026, 6, 16, 0))
        #expect(past.previous == date(2024, 6, 16, 0)..<date(2025, 6, 16, 0))
        #expect(past.cutoff == date(2025, 6, 15))
    }

    @Test func newYearsEve() {
        let runs = [run(date(2025, 12, 31, 23, 59, 59), 2), run(date(2026, 1, 1, 0), 3)]
        #expect(stat(.distance, .year, runs, date(2026, 1, 1, 8)).value == 3)
        #expect(stat(.distance, .month, runs, date(2026, 1, 1, 8)).value == 3)
        #expect(stat(.distance, .past12, runs, date(2026, 1, 1, 8)).value == 5)
        #expect(stat(.distance, .year, runs, date(2025, 12, 31, 23, 59, 59)).value == 2)
    }

    @Test func timeZones() {
        // 11 pm on New Year's Eve in Los Angeles is already 2026 in New York and London.
        let runs = [run(date(2025, 12, 31, 23), 4)]
        let now = date(2026, 1, 5)
        #expect(stat(.distance, .year, runs, now).value == 0)
        #expect(stat(.distance, .year, runs, now, calendar("America/New_York")).value == 4)
        #expect(stat(.distance, .year, runs, now, calendar("Europe/London")).value == 4)
    }

    @Test func leapDayAsNow() {
        let now = date(2028, 2, 29)
        #expect(Periods(.year, now: now, calendar: la).cutoff == date(2027, 2, 28))
        let past = Periods(.past12, now: now, calendar: la)
        #expect(past.current == date(2027, 3, 1, 0)..<date(2028, 3, 1, 0))
        #expect(past.previous == date(2026, 3, 1, 0)..<date(2027, 3, 1, 0))
        #expect(past.cutoff == date(2027, 2, 28))
        #expect(Periods(.month, now: now, calendar: la).cutoff == date(2028, 1, 29))
        let runs = [run(date(2027, 2, 28, 11), 2), run(date(2027, 2, 28, 13), 5), run(date(2028, 2, 29, 7), 3)]
        let year = stat(.distance, .year, runs, now)
        #expect(year.value == 3)
        #expect(close(year.change, 0.5))
    }

    @Test func dayBeforeLeapDay() {
        // Tomorrow is Feb 29, so the current year starts on Feb 28, 2027.
        let past = Periods(.past12, now: date(2028, 2, 28), calendar: la)
        #expect(past.current == date(2027, 2, 28, 0)..<date(2028, 2, 29, 0))
        #expect(past.previous == date(2026, 2, 28, 0)..<date(2027, 2, 28, 0))
        // A Feb 28, 2027 run is current only, though it is before the cutoff's time.
        let runs = [run(date(2027, 2, 28, 7), 5), run(date(2026, 3, 1), 2)]
        let distance = stat(.distance, .past12, runs, date(2028, 2, 28))
        #expect(distance.value == 5)
        #expect(close(distance.change, 1.5))
        #expect(distance.previous.last?.date == past.current.upperBound)
    }

    @Test func leapDayAsPreviousRun() {
        let runs = [run(date(2028, 2, 28, 18), 1), run(date(2028, 2, 29, 7), 2)]
        let now = date(2029, 2, 28)
        let year = stat(.distance, .year, runs, now)
        // Cutoff Feb 28, 2028 at noon is before both.
        #expect(year.change == nil)
        // Feb 29 has no date in 2029. It stays in February and never runs backwards.
        #expect(year.previous == [
            LinePoint(date: date(2029, 1, 1, 0), value: 0),
            LinePoint(date: date(2029, 2, 28, 18), value: 3),
            LinePoint(date: date(2030, 1, 1, 0), value: 3),
        ])
        #expect(stat(.distance, .month, runs, date(2029, 2, 10)).value == 0)
    }

    @Test func marchThirtyFirstAgainstFebruary() {
        let now = date(2026, 3, 31)
        #expect(Periods(.month, now: now, calendar: la).cutoff == date(2026, 3, 1, 0))
        let runs = [run(date(2026, 2, 28, 23), 4), run(date(2026, 3, 1, 0), 5)]
        let month = stat(.distance, .month, runs, now)
        #expect(month.value == 5)
        #expect(close(month.change, 0.25))
        // February ends after 28 days.
        #expect(month.previous.map(\.date) == [date(2026, 3, 1, 0), date(2026, 3, 28, 23), date(2026, 3, 29, 0)])
    }

    @Test func longerPreviousMonthIsClamped() {
        let runs = [run(date(2026, 3, 30), 2), run(date(2026, 3, 31), 3)]
        let month = stat(.distance, .month, runs, date(2026, 4, 30))
        #expect(month.previous == [
            LinePoint(date: date(2026, 4, 1, 0), value: 0),
            LinePoint(date: date(2026, 4, 30), value: 2),
            LinePoint(date: date(2026, 5, 1, 0), value: 5),
        ])
    }

    @Test func januaryAgainstDecember() {
        let now = date(2026, 1, 15)
        let periods = Periods(.month, now: now, calendar: la)
        #expect(periods.previous == date(2025, 12, 1, 0)..<date(2026, 1, 1, 0))
        #expect(periods.cutoff == date(2025, 12, 15))
        let runs = [run(date(2025, 12, 10), 4), run(date(2025, 12, 20), 9), run(date(2026, 1, 3), 6)]
        #expect(close(stat(.distance, .month, runs, now).change, 0.5))
        #expect(stat(.distance, .month, runs, now).previous.last == LinePoint(date: date(2026, 2, 1, 0), value: 13))
    }

    @Test(arguments: [(3, 8), (11, 1)]) func daylightSaving(month: Int, day: Int) {
        let runs = [run(date(2026, month, day, 0, 30), 1), run(date(2026, month, day, 23, 30), 2),
                    run(date(2026, month, day + 1, 0), 4)]
        let now = date(2026, month, day, 23, 45)
        #expect(stat(.distance, .month, runs, now).value == 3)
        let past = Periods(.past12, now: now, calendar: la)
        #expect(past.current.upperBound == date(2026, month, day + 1, 0))
        #expect(stat(.distance, .past12, runs, now).value == 3)
        // The same wall time a month earlier.
        #expect(Periods(.month, now: now, calendar: la).cutoff == date(2026, month - 1, day, 23, 45))
    }

    @Test func cutoffInTheSkippedHour() {
        // 2:30 doesn't exist on Mar 8, 2026.
        let cutoff = Periods(.month, now: date(2026, 4, 8, 2, 30), calendar: la).cutoff
        #expect(cutoff >= date(2026, 3, 8, 1, 59) && cutoff <= date(2026, 3, 8, 4))
    }

    @Test func earliestStart() {
        // 30 days before the earliest previous period, for the pace line's head start.
        #expect(Periods.earliestStart(now: date(2026, 6, 15), calendar: la) == date(2024, 5, 17, 0))
        #expect(Periods.earliestStart(now: date(2026, 12, 31), calendar: la) == date(2024, 12, 2, 0))
    }
}

/// Where the pace line starts with no runs in the 30 days before.
struct PaceLineTests {
    let now = date(2026, 6, 15)
    /// The plan's worked example, as miles and seconds.
    let example: [(Double, Double)] = [(1, 900), (4, 2400), (5, 2700), (5, 2700), (5, 2700), (10, 5000)]

    /// The first `count` example runs on consecutive days.
    func runs(_ count: Int, year: Int, month: Int) -> [Run] {
        example.prefix(count).enumerated().map { day, run in
            Run(start: date(year, month, day + 1), miles: run.0, feet: 0, seconds: run.1)
        }
    }

    @Test(arguments: [Span.year, .past12], [4, 5, 6]) func longSpans(span: Span, count: Int) {
        // Last period's runs, outside the 30 days before this one. They shift onto this month.
        let month = span == .year ? 6 : 3
        let both = runs(count, year: 2026, month: 6) + runs(count, year: 2025, month: month)
        let pace = stat(.pace, span, both, now)
        let first = count < 5 ? 1 : 5
        let end = Periods(span, now: now, calendar: la).current.upperBound

        #expect(pace.current.map(\.date) == (first...count).map { date(2026, 6, $0) } + [now])
        #expect(pace.previous.map(\.date) == (first...count).map { date(2026, month, $0) } + [end])
        for line in [pace.current, pace.previous] {
            switch count {
            case 4:
                #expect(line.first?.value == 900)
                #expect(close(line.last?.value, 8700.0 / 15))
            case 5:
                #expect(line.map(\.value) == [570, 570])
            default:
                #expect(line.first?.value == 570)
                #expect(close(line.last?.value, 16_400.0 / 30))
            }
        }
        // The headline and change still use every run.
        #expect(pace.value == pace.current.last?.value)
        #expect(close(pace.change, 0))
    }

    @Test(arguments: [4, 5, 6]) func monthStartsAtTheFirstRun(count: Int) {
        let pace = stat(.pace, .month, runs(count, year: 2026, month: 6), now)
        #expect(pace.current.map(\.date) == (1...count).map { date(2026, 6, $0) } + [now])
        #expect(pace.current.first?.value == 900)
        // Last month alone, with nothing before it.
        let previous = stat(.pace, .month, runs(count, year: 2026, month: 5), now).previous
        #expect(previous.map(\.date) == (1...count).map { date(2026, 6, $0) } + [date(2026, 7, 1, 0)])
        #expect(previous.first?.value == 900)
    }

    @Test func workedExample() {
        #expect(Format.value(stat(.pace, .year, runs(5, year: 2026, month: 6), now).current.first?.value, .pace)
            == "9'30\"/mi")
        let six = stat(.pace, .year, runs(6, year: 2026, month: 6), now)
        #expect(Format.value(six.value, .pace) == "9'07\"/mi")
    }

    @Test func linesAreCountedSeparately() {
        let pace = stat(.pace, .year, runs(4, year: 2026, month: 6) + runs(6, year: 2025, month: 6), now)
        #expect(pace.current.first?.date == date(2026, 6, 1))
        #expect(pace.previous.first?.date == date(2026, 6, 5))
        // The previous runs before the cutoff still all count.
        #expect(close(pace.change, (16_400.0 / 30 - 8700.0 / 15) / (16_400.0 / 30)))
    }

    @Test func runsWithoutDistanceDontCount() {
        let treadmill = run(date(2026, 1, 1), 0, 0, 900)
        let four = stat(.pace, .year, [treadmill] + runs(4, year: 2026, month: 6), now)
        #expect(four.current.first?.date == date(2026, 6, 1))
        let five = stat(.pace, .year, [treadmill] + runs(5, year: 2026, month: 6), now)
        #expect(five.current.first == LinePoint(date: date(2026, 6, 5), value: 570))
    }

    @Test func countsRunsBeforeMergingStartTimes() {
        // The 4th and 5th runs start together, so only four dates are left.
        var same = runs(5, year: 2026, month: 6)
        same[4] = run(date(2026, 6, 4), 5, 0, 2700)
        let pace = stat(.pace, .year, same, now)
        #expect(pace.current == [LinePoint(date: date(2026, 6, 4), value: 570), LinePoint(date: now, value: 570)])
    }

    @Test func otherMetricsStartAtZero() {
        let distance = stat(.distance, .year, runs(6, year: 2026, month: 6), now)
        #expect(distance.current.first == LinePoint(date: date(2026, 1, 1, 0), value: 0))
        #expect(distance.current.count == 8)
    }

    @Test func axisFitsOnlyDrawnPoints() {
        let pace = stat(.pace, .year, runs(6, year: 2026, month: 6), now)
        let axis = ChartAxis(.pace, values: pace.current.map(\.value))
        // The skipped 900 s/mi doesn't stretch it.
        #expect(axis.bottom < 600)
    }
}

struct DataTests {
    let now = date(2026, 6, 15)

    @Test(arguments: Span.allCases) func empty(span: Span) {
        let distance = stat(.distance, span, [], now)
        #expect(distance.value == 0)
        #expect(distance.change == nil)
        #expect(distance.current.map(\.value) == [0, 0])
        #expect(distance.current.last?.date == now)
        #expect(distance.previous.isEmpty)
        let pace = stat(.pace, span, [], now)
        #expect(pace.value == nil)
        #expect(pace.change == nil)
        #expect(pace.current.isEmpty && pace.previous.isEmpty)
    }

    @Test func onlyCurrent() {
        let runs = [run(date(2026, 6, 2), 3)]
        for span in Span.allCases {
            #expect(stat(.distance, span, runs, now).value == 3)
            #expect(stat(.distance, span, runs, now).change == nil)
            #expect(stat(.pace, span, runs, now).change == nil)
            for metric in Metric.allCases {
                #expect(stat(metric, span, runs, now).previous.isEmpty)
            }
        }
    }

    /// Runs that climbed nothing are still data, so their line stays.
    @Test func previousRunsWithNoElevation() {
        let runs = [run(date(2025, 3, 2), 3, 0)]
        #expect(stat(.elevation, .year, runs, now).previous.map(\.value) == [0, 0, 0])
    }

    @Test func onlyPrevious() {
        let runs = [run(date(2025, 3, 2), 3)]
        for span in [Span.year, .past12] {
            #expect(stat(.distance, span, runs, now).value == 0)
            #expect(stat(.distance, span, runs, now).change == nil)
            #expect(stat(.pace, span, runs, now).value == nil)
            #expect(stat(.pace, span, runs, now).change == nil)
            #expect(stat(.distance, span, runs, now).previous.last?.value == 3)
        }
    }

    @Test func missingElevationHidesChange() {
        let runs = [run(date(2025, 3, 2), 3, 0), run(date(2026, 3, 2), 3, 50)]
        #expect(stat(.elevation, .year, runs, now).change == nil)
    }

    @Test func runsWithoutDistanceAreSkippedForPace() {
        let runs = [run(date(2026, 1, 2), 0, 40, 900), run(date(2026, 1, 3), 2, 0, 1000)]
        #expect(stat(.pace, .year, runs, now).value == 500)
        #expect(stat(.pace, .year, runs, now).current.map(\.date) == [date(2026, 1, 3), now])
        #expect(stat(.elevation, .year, runs, now).value == 40)
    }

    @Test func indoorAndOutdoorBothCount() {
        // An indoor run has no elevation.
        let outdoor = run(date(2026, 6, 2), 4, 300, 2000)
        let indoor = run(date(2026, 6, 3), 6, 0, 3600)
        for span in Span.allCases {
            #expect(stat(.distance, span, [outdoor, indoor], now).value == 10)
            #expect(stat(.elevation, span, [outdoor, indoor], now).value == 300)
            #expect(stat(.pace, span, [outdoor, indoor], now).value == 560)
        }
    }

    @Test func paceIsTotalsNotAnAverage() {
        let runs = [run(date(2026, 1, 2), 1, 0, 600), run(date(2026, 1, 3), 9, 0, 4500)]
        #expect(stat(.pace, .year, runs, now).value == 510)
    }

    @Test func unsortedAndSameStart() {
        let start = date(2026, 2, 1)
        let runs = [run(date(2026, 5, 1), 5), run(start, 2), run(date(2026, 1, 3), 1), run(start, 3)]
        let distance = stat(.distance, .year, runs, now)
        #expect(distance.value == 11)
        #expect(distance.current.map(\.value) == [0, 1, 6, 11, 11])
        #expect(distance.current.map(\.date) == [date(2026, 1, 1, 0), date(2026, 1, 3), start, date(2026, 5, 1), now])
    }

    @Test func runAtTheStartOrAtNow() {
        let runs = [run(date(2026, 1, 1, 0), 2), run(now, 3)]
        let distance = stat(.distance, .year, runs, now)
        #expect(distance.current == [
            LinePoint(date: date(2026, 1, 1, 0), value: 2), LinePoint(date: now, value: 5),
        ])
    }

    @Test(arguments: [date(2026, 12, 30), date(2026, 6, 15), date(2027, 1, 2)]) func demoMixesInIndoorRuns(now: Date) {
        let runs = DemoRuns.make(now: now, calendar: la)
        #expect(runs.contains { $0.feet == 0 })
        #expect(runs.contains { $0.feet > 0 })
    }

    @Test func randomRunsMatchBruteForce() {
        var random = SeededGenerator(state: 42)
        let cal = la
        // Lexicographic local dates, so membership doesn't reuse Periods.
        func day(_ date: Date) -> Int {
            let c = cal.dateComponents([.year, .month, .day], from: date)
            return c.year! * 10_000 + c.month! * 100 + c.day!
        }
        let origin = date(2023, 1, 1, 0)

        for trial in 0..<300 {
            // Every few trials, land on a date near a leap day or New Year.
            let special = [date(2028, 2, 28, 15), date(2028, 2, 29, 15), date(2026, 12, 31, 23), date(2027, 1, 1, 0, 1)]
            let now = trial % 10 < 4 ? special[trial % 10]
                : origin.addingTimeInterval(.random(in: 2.5...5, using: &random) * 365 * 86_400)
            let runs = (0..<Int.random(in: 0...60, using: &random)).map { _ in
                run(now.addingTimeInterval(.random(in: -900...10, using: &random) * 86_400),
                    Bool.random(using: &random) ? .random(in: 0...20, using: &random) : 3,
                    .random(in: 0...900, using: &random), .random(in: 600...9000, using: &random))
            }
            let tomorrow = cal.date(byAdding: .day, value: 1, to: now)!
            let yearStart = day(cal.date(byAdding: .year, value: -1, to: tomorrow)!)

            for span in Span.allCases {
                let included = runs.filter { run in
                    guard run.start <= now else { return false }
                    switch span {
                    case .month: return day(run.start) / 100 == day(now) / 100
                    case .year: return day(run.start) / 10_000 == day(now) / 10_000
                    case .past12: return day(run.start) >= yearStart
                    }
                }
                let miles = included.reduce(0) { $0 + $1.miles }
                let feet = included.reduce(0) { $0 + $1.feet }
                let timed = included.filter { $0.miles > 0 }
                let pace = timed.reduce(0) { $0 + $1.seconds } / timed.reduce(0) { $0 + $1.miles }

                for (metric, expected) in [(Metric.distance, miles), (.elevation, feet), (.pace, pace)] {
                    let result = stat(metric, span, runs, now)
                    if metric == .pace && timed.isEmpty {
                        #expect(result.value == nil)
                    } else {
                        #expect(close(result.value, expected, 1e-6), "\(span) \(metric) trial \(trial)")
                    }
                    #expect(result.current.last?.value == result.value)
                    for line in [result.current, result.previous] {
                        #expect(zip(line, line.dropFirst()).allSatisfy { $0.date < $1.date })
                    }
                    let axis = Periods(span, now: now, calendar: cal).current
                    #expect(result.previous.allSatisfy { $0.date >= axis.lowerBound && $0.date <= axis.upperBound })
                }
            }
        }
    }

    @Test(arguments: [date(2026, 12, 30), date(2026, 6, 15), date(2027, 1, 2)]) func demoRuns(now: Date) {
        let runs = DemoRuns.make(now: now, calendar: la)
        #expect(runs.allSatisfy { $0.start <= now && $0.miles > 0 && $0.seconds > 0 })
        #expect(runs.first!.start < Periods.earliestStart(now: now, calendar: la))
        // The same day always gets the same run.
        let later = DemoRuns.make(now: now.addingTimeInterval(30 * 86_400), calendar: la)
        let last = runs.last!
        #expect(later.contains { $0.start == last.start && $0.miles == last.miles })
    }
}

struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var x = state
        x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
        x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
        return x ^ (x >> 31)
    }
}
