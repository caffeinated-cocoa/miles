import SwiftUI
import WidgetKit

@main
struct MilesWidgets: WidgetBundle {
    var body: some Widget {
        DistanceWidget()
        ElevationWidget()
        PaceWidget()
    }
}

struct DistanceWidget: Widget {
    var body: some WidgetConfiguration { statWidget(.distance, kind: "Distance") }
}

struct ElevationWidget: Widget {
    var body: some WidgetConfiguration { statWidget(.elevation, kind: "Elevation") }
}

struct PaceWidget: Widget {
    var body: some WidgetConfiguration { statWidget(.pace, kind: "Pace") }
}

private func statWidget(_ metric: Metric, kind: String) -> some WidgetConfiguration {
    AppIntentConfiguration(kind: kind, intent: TimeRangeIntent.self, provider: StatProvider(metric: metric)) {
        StatWidgetView(entry: $0)
    }
    .configurationDisplayName(metric.title)
    .supportedFamilies([.systemSmall, .systemMedium])
    .contentMarginsDisabled()
}

/// The number, with the current line rising in the space below it.
struct StatWidgetView: View {
    let entry: StatEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode

    private var medium: Bool { family == .systemMedium }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Running")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(entry.metric.color)
                    .widgetAccentable()
                Text(Format.value(entry.value, entry.metric, span: entry.span))
                    .font(.system(size: medium ? 40 : 32, weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                HStack(spacing: 5) {
                    Text(entry.span.title)
                        .foregroundStyle(.secondary)
                    if let change = entry.change {
                        ChangeText(change: change)
                    }
                }
                .font(medium ? .subheadline : .footnote)
                .minimumScaleFactor(0.7)
            }
            .lineLimit(1)
            .padding(.horizontal, 14)
            .padding(.top, 13)
            chart
                // Clear of the text, whatever the widget's size.
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        // Dark even when the phone is light.
        .environment(\.colorScheme, .dark)
        // Opens the app on this time range.
        .widgetURL(URL(string: "miles://\(entry.span.rawValue)"))
        // Tinted and clear modes remove this, so the chart is part of the content above.
        .containerBackground(for: .widget) {
            Color(.secondarySystemGroupedBackground)
                .environment(\.colorScheme, .dark)
        }
    }

    private var chart: some View {
        ZStack {
            ChartShape(line: entry.line, filled: true)
                .fill(LinearGradient(
                    colors: [entry.metric.color.opacity(mode == .fullColor ? 0.5 : 0.3), entry.metric.color.opacity(0.04)],
                    startPoint: .top, endPoint: .bottom))
            ChartShape(line: entry.line)
                .stroke(entry.metric.color, style: StrokeStyle(lineWidth: 3.5, lineCap: .butt, lineJoin: .round))
                .widgetAccentable()
        }
    }
}

/// The line across the whole width. Filled, it closes along the bottom edge.
private struct ChartShape: Shape {
    let line: [CGPoint]
    var filled = false

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard !line.isEmpty else { return path }
        // Room for the stroke above, and some fill below the lowest point.
        let top = rect.minY + 3, bottom = rect.maxY - rect.height * 0.2
        path.addLines(line.map {
            CGPoint(x: rect.minX + $0.x * rect.width, y: bottom - $0.y * (bottom - top))
        })
        if filled {
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
        return path
    }
}

private struct ChangeText: View {
    let change: Double

    var body: some View {
        let percent = Format.wholePercent(change)

        HStack(spacing: 1) {
            if percent != 0 {
                Image(systemName: percent > 0 ? "arrow.up" : "arrow.down")
                    .imageScale(.small)
                    .accessibilityLabel(percent > 0 ? "Up" : "Down")
            }
            Text(Format.percent(change))
        }
        .fontWeight(.semibold)
        .foregroundStyle(percent > 0 ? Color.green : percent < 0 ? .red : .secondary)
    }
}

#Preview("Distance", as: .systemSmall) {
    DistanceWidget()
} timeline: {
    StatEntry.demo(.distance, .year)
    StatEntry(.distance, .year, runs: nil, date: .now)
}

#Preview("Pace", as: .systemMedium) {
    PaceWidget()
} timeline: {
    StatEntry.demo(.pace, .past12)
}
