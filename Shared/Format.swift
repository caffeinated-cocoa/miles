import Foundation

enum Format {
    static let none = "–"
    private static let locale = Locale(identifier: "en_US")

    static func value(_ value: Double?, _ metric: Metric, span: Span = .year) -> String {
        guard let value else { return none }
        switch metric {
        case .distance: return distance(value, span)
        case .elevation: return "\(number(value, decimals: 0)) ft"
        case .pace: return "\(pace(value))/mi"
        }
    }

    /// Minutes and seconds, rounded before splitting.
    static func pace(_ secondsPerMile: Double) -> String {
        let total = Int(secondsPerMile.rounded())
        let seconds = total % 60
        return "\(total / 60)'\(seconds < 10 ? "0" : "")\(seconds)\""
    }

    /// The size of a change in whole percent. The arrow shows its direction.
    static func percent(_ change: Double) -> String {
        "\(number(Double(abs(wholePercent(change))), decimals: 0))%"
    }

    /// Zero means it is shown in gray with no arrow.
    static func wholePercent(_ change: Double) -> Int {
        Int((change * 100).rounded())
    }

    static func number(_ value: Double, decimals: Int) -> String {
        value.formatted(.number.precision(.fractionLength(decimals)).locale(locale))
    }

    /// The dates a share image covers, so that it still makes sense later.
    static func dates(_ span: Span, now: Date, calendar: Calendar, in period: Date? = nil) -> String {
        let start = Periods(span, now: now, calendar: calendar, in: period).current.lowerBound
        return switch span {
        case .month: string(start, "MMMM yyyy", calendar)
        case .year: string(start, "yyyy", calendar)
        case .past12: "\(string(start, "MMM yyyy", calendar)) – \(string(now, "MMM yyyy", calendar))"
        }
    }

    /// "Running" and the share image's caption.
    static func shareFileName(_ span: Span, now: Date, calendar: Calendar, in period: Date? = nil) -> String {
        "Running \(dates(span, now: now, calendar: calendar, in: period)).png"
    }

    /// A day being inspected. Past 12 months gives the year if it isn't this one,
    /// and the other spans leave it to the caption.
    static func day(_ date: Date, now: Date, calendar: Calendar, span: Span = .past12) -> String {
        let plain = span != .past12 || calendar.isDate(date, equalTo: now, toGranularity: .year)
        return string(date, plain ? "MMM d" : "MMM d, yyyy", calendar)
    }

    private static func string(_ date: Date, _ format: String, _ calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    /// The month or the days of a bar being inspected.
    static func bar(_ dates: Range<Date>, calendar: Calendar, span: Span) -> String {
        guard span == .month else { return string(dates.lowerBound, span == .year ? "MMM" : "MMM yyyy", calendar) }
        let last = dates.upperBound.addingTimeInterval(-1)
        return "\(string(dates.lowerBound, "MMM d", calendar))–\(string(last, "d", calendar))"
    }

    /// A label on the y axis, with no unit or thousands comma.
    static func axis(_ value: Double, _ metric: Metric) -> String {
        switch metric {
        case .distance: "\(Int(value.rounded()))"
        case .elevation:
            value < 1000
                ? "\(Int(value.rounded()))"
                : "\((value / 1000).formatted(.number.precision(.fractionLength(0...1)).grouping(.never).locale(locale)))k"
        case .pace: pace(value)
        }
    }

    private static func distance(_ miles: Double, _ span: Span) -> String {
        // A month always has a decimal. Otherwise 99.96 rounds to 100, which has none.
        let decimals = span == .month || (miles * 10).rounded() < 1000 ? 1 : 0
        return "\(number(miles, decimals: decimals)) mi"
    }
}
