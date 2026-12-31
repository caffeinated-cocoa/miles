import Foundation
import Testing

struct FormatTests {
    @Test func distance() {
        #expect(Format.value(0, .distance) == "0.0 mi")
        #expect(Format.value(15, .distance) == "15.0 mi")
        #expect(Format.value(99.94, .distance) == "99.9 mi")
        #expect(Format.value(99.96, .distance) == "100 mi")
        #expect(Format.value(1024.4, .distance) == "1,024 mi")
        #expect(Format.value(nil, .distance) == "–")
    }

    @Test func monthDistanceAlwaysHasADecimal() {
        #expect(Format.value(112.42, .distance, span: .month) == "112.4 mi")
        #expect(Format.value(100, .distance, span: .month) == "100.0 mi")
        #expect(Format.value(1024.4, .distance, span: .month) == "1,024.4 mi")
        #expect(Format.value(112.42, .distance, span: .past12) == "112 mi")
        #expect(Format.value(nil, .distance, span: .month) == "–")
    }

    @Test func shareDates() {
        #expect(Format.dates(.month, now: date(2026, 12, 30), calendar: la) == "December 2026")
        #expect(Format.dates(.year, now: date(2026, 12, 30), calendar: la) == "2026")
        #expect(Format.dates(.past12, now: date(2027, 3, 15), calendar: la) == "Mar 2026 – Mar 2027")
        #expect(Format.dates(.past12, now: date(2026, 12, 30), calendar: la) == "Dec 2025 – Dec 2026")
        #expect(Format.dates(.past12, now: date(2027, 3, 31), calendar: la) == "Apr 2026 – Mar 2027")
        #expect(Format.dates(.past12, now: date(2027, 1, 1, 0, 1), calendar: la) == "Jan 2026 – Jan 2027")
        #expect(Format.dates(.month, now: date(2027, 1, 1, 0, 1), calendar: la) == "January 2027")
        #expect(Format.dates(.year, now: date(2027, 1, 1, 0, 1), calendar: la) == "2027")
        // It's still New Year's Eve in Los Angeles.
        #expect(Format.dates(.year, now: date(2027, 1, 1, 3, in: calendar("Europe/London")), calendar: la) == "2026")
    }

    @Test func shareFileNames() {
        let now = date(2026, 12, 30)
        #expect(Format.shareFileName(.year, now: now, calendar: la) == "Running 2026.png")
        #expect(Format.shareFileName(.month, now: now, calendar: la) == "Running December 2026.png")
        #expect(Format.shareFileName(.past12, now: now, calendar: la) == "Running Dec 2025 – Dec 2026.png")
        #expect(Format.shareFileName(.month, now: now, calendar: la, in: date(2025, 3, 10)) == "Running March 2025.png")
    }

    @Test func axisLabels() {
        #expect(Format.axis(1200, .distance) == "1200")
        #expect(Format.axis(40, .distance) == "40")
        #expect(Format.axis(500, .elevation) == "500")
        #expect(Format.axis(1000, .elevation) == "1k")
        #expect(Format.axis(1500, .elevation) == "1.5k")
        #expect(Format.axis(30_000, .elevation) == "30k")
        #expect(Format.axis(465, .pace) == "7'45\"")
    }

    @Test func elevation() {
        #expect(Format.value(0, .elevation) == "0 ft")
        #expect(Format.value(38_209.7, .elevation) == "38,210 ft")
        #expect(Format.value(nil, .elevation) == "–")
    }

    @Test func pace() {
        #expect(Format.value(522, .pace) == "8'42\"/mi")
        #expect(Format.value(539.6, .pace) == "9'00\"/mi")
        #expect(Format.value(485, .pace) == "8'05\"/mi")
        #expect(Format.value(nil, .pace) == "–")
        #expect(Format.pace(510) == "8'30\"")
    }

    @Test func percent() {
        #expect(Format.percent(0.25) == "25%")
        #expect(Format.percent(-0.0643) == "6%")
        #expect(Format.percent(13.0 / 12) == "108%")
        #expect(Format.percent(12.5) == "1,250%")
        #expect(Format.wholePercent(0.004) == 0)
        #expect(Format.wholePercent(-0.004) == 0)
        #expect(Format.wholePercent(-0.006) == -1)
    }

    @Test func titles() {
        #expect(Span.allCases.map(\.title) == ["This Month", "This Year", "Past 12 Months"])
        #expect(Metric.allCases.map(\.title) == ["Distance", "Elevation", "Pace"])
    }
}
