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
        #expect(Span.allCases.map(\.caption) == ["This Month", "This Year", "Past Year"])
        #expect(Metric.allCases.map(\.title) == ["Distance", "Elevation", "Pace"])
    }
}
