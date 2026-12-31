import Charts
import SwiftUI

extension Metric {
    var color: Color {
        switch self {
        case .distance: .blue
        case .elevation: .green
        case .pace: .teal
        }
    }
}

/// The current period's line over the previous one.
struct StatChart: View {
    let metric: Metric
    let span: Span
    /// The dates along the bottom.
    let dates: Range<Date>
    /// Nil until there are runs to draw.
    let stat: Stat?
    let calendar: Calendar

    var body: some View {
        // The fill and the line are drawn from the same points.
        let current = Smoothing.smooth(stat?.current ?? [], width: span.smoothingWidth)
        let previous = Smoothing.smooth(stat?.previous ?? [], width: span.smoothingWidth)
        let values = (current + previous).map(\.value)
        let axis = ChartAxis(metric, values: values)

        Chart {
            ForEach(current, id: \.date) { point in
                AreaMark(x: .value("Date", point.date),
                         yStart: .value("Base", axis.bottom),
                         yEnd: .value(metric.title, point.value))
                    .foregroundStyle(LinearGradient(
                        colors: [metric.color.opacity(0.35), metric.color.opacity(0.02)],
                        startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.monotone)
            }
            ForEach(previous, id: \.date) { point in
                line(point, series: "Previous")
                    .foregroundStyle(Color(.tertiaryLabel))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .butt, lineJoin: .round))
            }
            ForEach(current, id: \.date) { point in
                line(point, series: "Current")
                    .foregroundStyle(metric.color)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .butt, lineJoin: .round))
                    // A cap is square to the line, so on a slope a corner would poke past the fill.
                    .mask {
                        // Taller than the plot, so a line along its edge keeps its whole width.
                        let height = axis.top - axis.bottom
                        RectangleMark(xStart: .value("Start", current[0].date),
                                      xEnd: .value("End", current[current.count - 1].date),
                                      yStart: .value("Below", axis.bottom - height),
                                      yEnd: .value("Above", axis.top + height))
                    }
            }
        }
        .chartXScale(domain: dates.lowerBound...dates.upperBound)
        .chartYScale(domain: [axis.bottom, axis.top])
        .chartYAxis {
            AxisMarks(position: .trailing, values: axis.ticks) { mark in
                AxisGridLine()
                AxisValueLabel {
                    // A fixed width lines up the three plots. Empty charts have no numbers.
                    Text(values.isEmpty ? "" : Format.axis(mark.as(Double.self) ?? 0, metric))
                        .frame(width: 46, alignment: .leading)
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: dateTicks) { mark in
                AxisTick(length: 4)
                AxisValueLabel(anchor: .topLeading, collisionResolution: .disabled) {
                    // Keeps the letter of a month that starts just before the end.
                    if let date = mark.as(Date.self) { Text(label(date)).fixedSize() }
                }
            }
        }
    }

    private func line(_ point: LinePoint, series: String) -> some ChartContent {
        LineMark(x: .value("Date", point.date), y: .value(metric.title, point.value),
                 series: .value("Period", series))
            .interpolationMethod(.monotone)
    }

    /// Days 1, 8, 15, 22 and 29 of a month, or each month's start.
    private var dateTicks: [Date] {
        if span == .month {
            return [0, 7, 14, 21, 28]
                .map { calendar.date(byAdding: .day, value: $0, to: dates.lowerBound)! }
                .filter { dates.contains($0) }
        }
        var month = calendar.dateInterval(of: .month, for: dates.lowerBound)!.start
        var ticks: [Date] = []
        while month < dates.upperBound {
            if dates.contains(month) { ticks.append(month) }
            month = calendar.date(byAdding: .month, value: 1, to: month)!
        }
        return ticks
    }

    private func label(_ date: Date) -> String {
        span == .month
            ? "\(calendar.component(.day, from: date))"
            : calendar.veryShortStandaloneMonthSymbols[calendar.component(.month, from: date) - 1]
    }
}
