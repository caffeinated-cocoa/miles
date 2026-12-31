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

/// The points a chart draws. Smoothing is done once, not on every redraw.
struct ChartLines {
    let current: [LinePoint]
    let previous: [LinePoint]

    init(_ stat: Stat?, _ span: Span) {
        current = Smoothing.smooth(stat?.current ?? [], width: span.smoothingWidth)
        previous = Smoothing.smooth(stat?.previous ?? [], width: span.smoothingWidth)
    }
}

/// The current period's line, or its bars, over the previous one's.
struct StatChart: View {
    /// The label column on the right is as wide as this, in every card.
    static let widestLabel = "12'30\""
    /// Digits of one width, so that no other pace is wider.
    static let labelFont = Font.caption2.monospacedDigit()

    let metric: Metric
    let span: Span
    /// The dates along the bottom.
    let dates: Range<Date>
    let lines: ChartLines
    let calendar: Calendar
    /// The date under a finger.
    @Binding var selection: Date?
    /// Where to mark the inspected day.
    var marker: Date?
    /// Bars to draw instead of the lines, and the one being inspected.
    var bars: [PaceBar]?
    var selectedBar: PaceBar?
    /// Whether the drag under way set off sideways. It resets even if the drag is cancelled.
    @GestureState private var sideways: Bool?

    var body: some View {
        // The fill and the line are drawn from the same points.
        let (current, previous) = (lines.current, lines.previous)
        let values = bars?.flatMap { [$0.value, $0.previous] }.compactMap { $0 } ?? (current + previous).map(\.value)
        // Room for the slowest bar to stand on.
        let room = bars == nil || values.isEmpty ? [] : [values.max()! + max(values.max()! - values.min()!, 20) * 0.35]
        let axis = ChartAxis(metric, values: values + room)

        Chart {
            ForEach(bars ?? []) { bar in marks(bar, bottom: axis.bottom) }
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
                    .foregroundStyle(metric.color.opacity(0.35))
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .butt, lineJoin: .round))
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
            if let marker {
                RuleMark(x: .value("Day", marker))
                    .foregroundStyle(Color(.secondaryLabel))
                    .lineStyle(StrokeStyle(lineWidth: 1))
            }
        }
        .chartXSelection(value: $selection)
        // The built-in gesture waits for a long press, and keeps the page from scrolling. This one
        // starts on a short sideways drag. It waits long enough for a vertical drag to scroll.
        .chartGesture { proxy in
            DragGesture(minimumDistance: 15)
                .updating($sideways) { drag, sideways, _ in
                    if sideways == nil {
                        sideways = abs(drag.translation.width) > abs(drag.translation.height)
                    }
                }
                .onChanged { drag in
                    if sideways == true { proxy.selectXValue(at: drag.location.x) }
                }
        }
        .onChange(of: sideways) {
            if sideways == nil { selection = nil }
        }
        .chartXScale(domain: dates.lowerBound...dates.upperBound)
        .chartYScale(domain: [axis.bottom, axis.top])
        .chartYAxis {
            AxisMarks(position: .trailing, values: axis.ticks) { mark in
                AxisGridLine()
                AxisValueLabel {
                    // One width lines up the three plots. Empty charts have no numbers.
                    let value = mark.as(Double.self) ?? 0
                    Text(Self.widestLabel)
                        .hidden()
                        .overlay(alignment: .leading) {
                            if !values.isEmpty {
                                Text(Format.axis(value, metric))
                                    .fixedSize()
                                    // Spoken with its unit.
                                    .accessibilityLabel(Format.value(value, metric))
                            }
                        }
                        .font(Self.labelFont)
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

    /// This period's bar in front of the last one's. Where the last one is lower, a notch shows its height.
    @ChartContentBuilder
    private func marks(_ bar: PaceBar, bottom: Double) -> some ChartContent {
        let length = bar.dates.upperBound.timeIntervalSince(bar.dates.lowerBound)
        let start = bar.dates.lowerBound.addingTimeInterval(length * 0.12)
        let end = bar.dates.upperBound.addingTimeInterval(length * -0.12)
        let faded = selectedBar != nil && selectedBar != bar
        if let previous = bar.previous {
            RectangleMark(xStart: .value("Start", start), xEnd: .value("End", end),
                          yStart: .value("Base", bottom), yEnd: .value("Previous", previous))
                .foregroundStyle(metric.color.opacity(faded ? 0.15 : 0.35))
                .cornerRadius(3)
        }
        if let value = bar.value {
            // Opaque, so that the bar behind doesn't show through.
            RectangleMark(xStart: .value("Start", start), xEnd: .value("End", end),
                          yStart: .value("Base", bottom), yEnd: .value(metric.title, value))
                .foregroundStyle(faded ? metric.color.mix(with: .black, by: 0.55) : metric.color)
                .cornerRadius(3)
            if let previous = bar.previous, previous > value {
                RuleMark(xStart: .value("Start", start), xEnd: .value("End", end), y: .value("Previous", previous))
                    .foregroundStyle(.black.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1.5))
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
