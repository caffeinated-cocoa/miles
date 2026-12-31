import Foundation

struct Run: Equatable, Identifiable {
    let id: UUID
    let start: Date
    let miles: Double
    let feet: Double
    let seconds: Double

    init(id: UUID = UUID(), start: Date, miles: Double, feet: Double, seconds: Double) {
        self.id = id
        self.start = start
        self.miles = miles
        self.feet = feet
        self.seconds = seconds
    }
}

enum Span: String, CaseIterable {
    case month, year, past12

    /// The segmented control's label. The caption under the title says which month or year.
    var segment: String {
        switch self {
        case .month: "Month"
        case .year: "Year"
        case .past12: title
        }
    }

    var title: String {
        switch self {
        case .month: "This Month"
        case .year: "This Year"
        case .past12: "Past 12 Months"
        }
    }

    var caption: String {
        self == .past12 ? "Past Year" : title
    }
}

enum Metric: CaseIterable {
    case distance, elevation, pace

    var title: String {
        switch self {
        case .distance: "Distance"
        case .elevation: "Elevation"
        case .pace: "Pace"
        }
    }
}
