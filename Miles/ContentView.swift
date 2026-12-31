import SwiftUI

struct ContentView: View {
    let model: RunsModel
    @State var span: Span

    var body: some View {
        NavigationStack {
            Group {
                if model.runs?.isEmpty == true {
                    ContentUnavailableView("No Runs", systemImage: "figure.run")
                } else {
                    stats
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

    private var stats: some View {
        let calendar = Calendar.current
        let dates = Periods(span, now: model.now, calendar: calendar).current

        return VStack(spacing: 10) {
            Picker("Time Range", selection: $span) {
                ForEach(Span.allCases, id: \.self) { Text($0.title) }
            }
            .pickerStyle(.segmented)

            ForEach(Metric.allCases, id: \.self) { metric in
                StatSection(
                    metric: metric, span: span, dates: dates,
                    stat: model.runs.map { Stat(metric, span, runs: $0, now: model.now, calendar: calendar) },
                    failed: model.failed, calendar: calendar)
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
    let metric: Metric
    let span: Span
    let dates: Range<Date>
    let stat: Stat?
    let failed: Bool
    let calendar: Calendar
    /// A smaller header, for the share image's shorter cards.
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(metric.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline) {
                    // Blank while the first query runs.
                    Text(stat == nil && !failed ? " " : Format.value(stat?.value, metric, span: span))
                        .font(.system(compact ? .title : .largeTitle, design: .rounded, weight: .semibold))
                        .contentTransition(.numericText())
                    Spacer()
                    if let change = stat?.change { ChangeLabel(change: change) }
                }
                .lineLimit(1)
            }
            .accessibilityElement(children: .combine)

            StatChart(metric: metric, span: span, dates: dates, stat: stat, calendar: calendar)
        }
    }
}

private struct ChangeLabel: View {
    let change: Double

    var body: some View {
        let percent = Format.wholePercent(change)

        HStack(spacing: 2) {
            if percent != 0 {
                Image(systemName: percent > 0 ? "arrow.up" : "arrow.down")
                    .imageScale(.small)
                    .accessibilityLabel(percent > 0 ? "Up" : "Down")
            }
            Text(Format.percent(change))
        }
        .font(.system(.headline, design: .rounded))
        .foregroundStyle(percent > 0 ? Color.green : percent < 0 ? .red : .secondary)
    }
}
