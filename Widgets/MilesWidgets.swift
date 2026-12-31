import SwiftUI
import WidgetKit

@main
struct MilesWidgets: WidgetBundle {
    var body: some Widget {
        DistanceWidget()
    }
}

/// A bare widget to prove that reading Health works here.
struct DistanceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Distance", provider: DistanceProvider()) { entry in
            DistanceView(entry: entry)
        }
        .configurationDisplayName(Metric.distance.title)
        .supportedFamilies([.systemSmall])
    }
}

struct DistanceView: View {
    let entry: DistanceEntry

    var body: some View {
        VStack(alignment: .leading) {
            Text(Metric.distance.title)
                .font(.headline)
            Text(Span.year.caption)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(Format.value(entry.miles, .distance))
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Dark even when the phone is light.
        .environment(\.colorScheme, .dark)
        // Opens the app on the current year.
        .widgetURL(URL(string: "miles://year"))
        .containerBackground(for: .widget) {
            Color(.secondarySystemGroupedBackground)
                .environment(\.colorScheme, .dark)
        }
    }
}
