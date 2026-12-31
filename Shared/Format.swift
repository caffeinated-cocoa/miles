import Foundation

enum Format {
    static let none = "–"
    private static let locale = Locale(identifier: "en_US")

    static func value(_ value: Double?, _ metric: Metric) -> String {
        guard let value else { return none }
        switch metric {
        case .distance: return distance(value)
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

    private static func distance(_ miles: Double) -> String {
        // 99.96 rounds to 100, which has no decimal.
        let decimals = (miles * 10).rounded() < 1000 ? 1 : 0
        return "\(number(miles, decimals: decimals)) mi"
    }
}
