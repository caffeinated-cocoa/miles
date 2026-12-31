import SwiftUI

struct ContentView: View {
    let model: RunsModel
    @State var span: Span
    /// The height between the large title and the bottom of the screen, with the title expanded.
    @State private var height: CGFloat?

    var body: some View {
        NavigationStack {
            Group {
                if model.runs?.isEmpty == true {
                    ContentUnavailableView("No Runs", systemImage: "figure.run")
                } else {
                    scrollingStats
                }
            }
            // Extends behind the title and the segmented control.
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Running")
            .toolbarTitleDisplayMode(.large)
            .toolbar {
                if let share {
                    ToolbarItem(placement: .topBarTrailing) {
                        ShareLink(item: share, preview: SharePreview("Running", image: share))
                    }
                }
            }
        }
    }

    /// The selected time range as an image, once there are runs to show.
    private var share: ShareImage? {
        guard let runs = model.runs, !runs.isEmpty else { return nil }
        return ShareImage(span: span, runs: runs, now: model.now, calendar: .current)
    }

    /// The stats fill the screen, so scrolling only rubber-bands.
    private var scrollingStats: some View {
        GeometryReader { geometry in
            ScrollView {
                stats.frame(height: height ?? geometry.size.height)
            }
            .scrollBounceBehavior(.always)
            .scrollIndicators(.hidden)
            // A collapsing title makes more room, which must not stretch the cards. So keep the
            // smallest height, the one with the title expanded.
            .onChange(of: geometry.size.height, initial: true) { _, new in
                // The first layout pass has no size yet.
                if new > 0 { height = min(height ?? new, new) }
            }
        }
    }

    private var stats: some View {
        VStack(spacing: 10) {
            Picker("Time Range", selection: $span) {
                ForEach(Span.allCases, id: \.self) { Text($0.title) }
            }
            .pickerStyle(.segmented)

            ForEach(Metric.allCases, id: \.self) { metric in
                StatSection(
                    metric: metric, span: span, runs: model.runs, now: model.now,
                    failed: model.failed, calendar: .current)
                    .padding(12)
                    .frame(maxHeight: .infinity)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

struct StatSection: View {
    private let metric: Metric
    private let span: Span
    private let runs: [Run]?
    private let now: Date
    private let failed: Bool
    private let calendar: Calendar
    /// A smaller header, for the share image's shorter cards.
    private let compact: Bool
    private let stat: Stat?
    private let lines: ChartLines
    /// The date under a finger. It redraws only this card.
    @State private var selection: Date?

    init(metric: Metric, span: Span, runs: [Run]?, now: Date, failed: Bool, calendar: Calendar, compact: Bool = false) {
        self.metric = metric
        self.span = span
        self.runs = runs
        self.now = now
        self.failed = failed
        self.calendar = calendar
        self.compact = compact
        stat = runs.map { Stat(metric, span, runs: $0, now: now, calendar: calendar) }
        lines = ChartLines(stat, span)
    }

    private func numberFont(monospaced: Bool) -> Font {
        let font = Font.system(compact ? .title : .largeTitle, design: .rounded, weight: .semibold)
        return monospaced ? font.monospacedDigit() : font
    }

    var body: some View {
        let day = runs == nil ? nil : selection.map { Inspection.day(at: $0, span, now: now, calendar: calendar) }
        let value = day.map {
            Inspection.value(metric, span, runs: runs ?? [], day: $0, now: now, calendar: calendar)
        } ?? stat?.value

        VStack(alignment: .leading, spacing: compact ? 4 : 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(metric.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    // Blank while the first query runs.
                    Text(stat == nil && !failed ? " " : Format.value(value, metric, span: span))
                        // Digits of one width while dragging, so the date moves as little as possible.
                        .font(numberFont(monospaced: day != nil))
                        .contentTransition(.numericText())
                    Group {
                        if let day {
                            // Digits of one width, so the date moves as little as possible.
                            Text(Format.day(day, now: now, calendar: calendar))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        } else if let change = stat?.change {
                            ChangeLabel(change: change)
                        }
                    }
                    // The size of the stat's label.
                    .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 0)
                }
                .lineLimit(1)
            }
            .accessibilityElement(children: .combine)

            StatChart(
                metric: metric, span: span, dates: Periods(span, now: now, calendar: calendar).current,
                lines: lines, calendar: calendar, selection: $selection,
                // The middle of the day, or now if that is still to come.
                marker: day.map { min($0.addingTimeInterval(12 * 60 * 60), now) })
        }
    }
}

private struct ChangeLabel: View {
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
        .foregroundStyle(percent > 0 ? Color.green : percent < 0 ? .red : .secondary)
    }
}
