import AppIntents
import WidgetKit

/// The time ranges a widget can show.
enum TimeRange: String, AppEnum {
    case month, year, past12

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Time Range"
    static let caseDisplayRepresentations: [TimeRange: DisplayRepresentation] = [
        .month: "This Month",
        .year: "This Year",
        .past12: "Past 12 Months",
    ]

    var span: Span {
        switch self {
        case .month: .month
        case .year: .year
        case .past12: .past12
        }
    }
}

struct TimeRangeIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Time Range"

    @Parameter(title: "Time Range", default: .year)
    var range: TimeRange
}
