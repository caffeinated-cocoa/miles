import HealthKit
import WidgetKit

/// One stat over one time range, ready to draw.
struct StatEntry: TimelineEntry {
    let date: Date
    let metric: Metric
    let span: Span
    /// Nil if Health couldn't be read, or there is no pace to show.
    let value: Double?
    let change: Double?
    /// The current line, from 0 to 1 across and up.
    let line: [CGPoint]

    init(_ metric: Metric, _ span: Span, runs: [Run]?, date: Date) {
        self.date = date
        self.metric = metric
        self.span = span
        let stat = runs.map { Stat(metric, span, runs: $0, now: date, calendar: .current) }
        value = stat?.value
        change = stat?.change
        line = Self.normalize(Smoothing.smooth(stat?.current ?? [], width: span.smoothingWidth), metric)
    }

    static func demo(_ metric: Metric, _ span: Span) -> StatEntry {
        StatEntry(metric, span, runs: DemoRuns.make(now: .now, calendar: .current), date: .now)
    }

    private static func normalize(_ points: [LinePoint], _ metric: Metric) -> [CGPoint] {
        guard let first = points.first, let last = points.last, last.date > first.date else { return [] }
        let length = last.date.timeIntervalSince(first.date)
        var low = points.map(\.value).min()!, high = points.map(\.value).max()!
        // Pace varies little, so don't blow small changes up to the whole height.
        if metric == .pace, high - low < 40 {
            let middle = (high + low) / 2
            (low, high) = (middle - 20, middle + 20)
        }
        return points.map { point in
            var height = high > low ? (point.value - low) / (high - low) : 0
            // Faster is higher.
            if metric == .pace { height = 1 - height }
            return CGPoint(x: point.date.timeIntervalSince(first.date) / length, y: height)
        }
    }
}

struct StatProvider: AppIntentTimelineProvider {
    let metric: Metric

    func placeholder(in context: Context) -> StatEntry {
        .demo(metric, .year)
    }

    func snapshot(for intent: TimeRangeIntent, in context: Context) async -> StatEntry {
        let span = intent.range.span
        if context.isPreview { return .demo(metric, span) }
        let now = Date()
        return StatEntry(metric, span, runs: try? await runs(now: now), date: now)
    }

    func timeline(for intent: TimeRangeIntent, in context: Context) async -> Timeline<StatEntry> {
        let calendar = Calendar.current
        let span = intent.range.span
        let now = Date()
        do {
            let runs = try await runs(now: now)
            // The second entry starts the new day, and maybe a new month or year, without a refresh.
            let midnight = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: now)!)
            let entries = [now, midnight].map { StatEntry(metric, span, runs: runs, date: $0) }
            return Timeline(entries: entries, policy: .after(now.addingTimeInterval(60 * 60)))
        } catch {
            return Timeline(
                entries: [StatEntry(metric, span, runs: nil, date: now)],
                policy: .after(now.addingTimeInterval(15 * 60)))
        }
    }

    private func runs(now: Date) async throws -> [Run] {
        try await HealthQuery.workouts(from: HKHealthStore(), now: now, calendar: .current).map(Run.init)
    }
}
