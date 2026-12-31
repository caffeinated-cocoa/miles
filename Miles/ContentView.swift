import SwiftUI

struct ContentView: View {
    let model: RunsModel
    @State var span: Span
    /// A date in the earlier year or month being shown, or nil for the current one.
    /// Each is remembered while the app is open.
    @State private var year: Date?
    @State private var month: Date?

    var body: some View {
        NavigationStack {
            Group {
                if model.noRuns {
                    ContentUnavailableView("No Runs", systemImage: "figure.run")
                } else {
                    scrollingStats
                }
            }
            // Extends behind the title and the segmented control.
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Running")
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                if !model.noRuns {
                    ToolbarItem(placement: .largeSubtitle) {
                        PeriodCaption(
                            span: span, starts: span == .year ? model.years : model.months,
                            now: model.now, calendar: .current,
                            period: span == .year ? $year : $month)
                            // Under the title's leading edge. A custom subtitle is centered otherwise.
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        ShareLink(item: share, preview: SharePreview("Running", image: share))
                            .disabled(model.runs(span, in: period) == nil)
                    }
                }
            }
        }
        .onChange(of: Shown(span: span, period: period, now: model.now), initial: true) {
            model.show(span, in: period)
        }
        // A widget always shows the current period.
        .onOpenURL { url in
            (year, month) = (nil, nil)
            if let span = url.host().flatMap(Span.init) { self.span = span }
        }
    }

    /// The year or month chosen for the selected time range.
    private var period: Date? {
        switch span {
        case .month: month
        case .year: year
        case .past12: nil
        }
    }

    /// What is on screen, so the model can read it.
    private struct Shown: Equatable {
        let span: Span
        let period: Date?
        let now: Date
    }

    /// The selected time range as an image. It is only rendered when it is shared.
    private var share: ShareImage {
        ShareImage(
            span: span, period: period, runs: model.runs(span, in: period) ?? [], now: model.now,
            calendar: .current)
    }

    /// The stats fill the screen, so scrolling only rubber-bands.
    private var scrollingStats: some View {
        GeometryReader { geometry in
            ScrollView {
                stats.frame(height: geometry.size.height)
            }
            .scrollBounceBehavior(.always)
            .scrollIndicators(.hidden)
        }
    }

    private var stats: some View {
        VStack(spacing: 10) {
            Picker("Time Range", selection: $span) {
                ForEach(Span.allCases, id: \.self) { Text($0.segment) }
            }
            .pickerStyle(.segmented)

            ForEach(Metric.allCases, id: \.self) { metric in
                StatSection(
                    metric: metric, span: span, period: period, runs: model.runs(span, in: period),
                    now: model.now, failed: model.failed(span, in: period), calendar: .current)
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
    private let period: Date?
    private let runs: [Run]?
    private let now: Date
    private let failed: Bool
    private let calendar: Calendar
    /// A smaller header, for the share image's shorter cards.
    private let compact: Bool
    private let stat: Stat?
    private let lines: ChartLines
    /// Pace draws a bar per month, except in a single month.
    private let bars: [PaceBar]?
    /// The date under a finger. It redraws only this card.
    @State private var selection: Date?
    /// The time range that has been loading for long enough to show a placeholder.
    @State private var slow: LoadingRange?

    private struct LoadingRange: Equatable {
        let span: Span
        let period: Date?
    }

    init(
        metric: Metric, span: Span, period: Date?, runs: [Run]?, now: Date, failed: Bool, calendar: Calendar,
        compact: Bool = false
    ) {
        self.metric = metric
        self.span = span
        self.period = period
        self.runs = runs
        self.now = now
        self.failed = failed
        self.calendar = calendar
        self.compact = compact
        stat = runs.map { Stat(metric, span, runs: $0, now: now, calendar: calendar, in: period) }
        let barred = metric == .pace && span != .month
        lines = ChartLines(barred ? nil : stat, span)
        bars = !barred ? nil : runs.map {
            PaceBar.bars(span, runs: $0, now: now, calendar: calendar, in: period)
        } ?? []
    }

    private func numberFont(monospaced: Bool) -> Font {
        let font = Font.system(compact ? .title : .largeTitle, design: .rounded, weight: .semibold)
        return monospaced ? font.monospacedDigit() : font
    }

    var body: some View {
        let day = runs == nil ? nil : selection.map {
            Inspection.day(at: $0, span, now: now, calendar: calendar, in: period)
        }
        let bar = day.flatMap { day in bars?.first { $0.dates.contains(day) } }
        let value = bar != nil ? bar?.value : day.map {
            Inspection.value(metric, span, runs: runs ?? [], day: $0, now: now, calendar: calendar, in: period)
        } ?? stat?.value

        let loading = stat == nil && !failed ? LoadingRange(span: span, period: period) : nil

        VStack(alignment: .leading, spacing: compact ? 4 : 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(metric.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    // Blank for the first quarter second of loading, then a placeholder.
                    Group {
                        if loading == nil {
                            Text(Format.value(value, metric, span: span))
                                .contentTransition(.numericText())
                        } else if loading == slow {
                            Text(Format.value(placeholder, metric, span: span))
                                .redacted(reason: .placeholder)
                                // Or VoiceOver would read the made-up number.
                                .accessibilityHidden(true)
                        } else {
                            Text(" ")
                        }
                    }
                    // Digits of one width while dragging, so the date moves as little as possible.
                    .font(numberFont(monospaced: day != nil))
                    Group {
                        if let day {
                            // Digits of one width, so the date moves as little as possible.
                            Text(bar.map { Format.bar($0.dates, calendar: calendar, span: span) }
                                 ?? Format.day(day, now: now, calendar: calendar, span: span))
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
                metric: metric, span: span, dates: Periods(span, now: now, calendar: calendar, in: period).current,
                lines: lines, calendar: calendar, selection: $selection,
                // The middle of the day, or now if that is still to come.
                marker: bars != nil ? nil : day.map { min($0.addingTimeInterval(12 * 60 * 60), now) },
                bars: bars, selectedBar: bar)
                // Loaded data fades in over the empty chart, instead of its axes sliding.
                .id(stat == nil)
                .transition(.opacity)
        }
        .task(id: loading) {
            guard let loading else { return }
            do {
                try await Task.sleep(for: .milliseconds(250))
                withAnimation { slow = loading }
            } catch {}
        }
    }

    /// A typical value, for the placeholder to take its width from.
    private var placeholder: Double {
        switch metric {
        case .distance: 888
        case .elevation: 8888
        case .pace: 528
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
