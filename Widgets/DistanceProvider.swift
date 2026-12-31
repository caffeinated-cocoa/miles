import HealthKit
import WidgetKit

struct DistanceEntry: TimelineEntry {
    let date: Date
    /// Nil if Health couldn't be read.
    let miles: Double?

    init(date: Date, runs: [Run]?) {
        self.date = date
        miles = runs.flatMap { Stat(.distance, .year, runs: $0, now: date, calendar: .current).value }
    }

    static var demo: DistanceEntry {
        DistanceEntry(date: .now, runs: DemoRuns.make(now: .now, calendar: .current))
    }
}

struct DistanceProvider: TimelineProvider {
    func placeholder(in context: Context) -> DistanceEntry {
        .demo
    }

    func getSnapshot(in context: Context, completion: @escaping (DistanceEntry) -> Void) {
        if context.isPreview { return completion(.demo) }
        Task {
            let now = Date()
            completion(DistanceEntry(date: now, runs: try? await runs(now: now)))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DistanceEntry>) -> Void) {
        Task {
            let calendar = Calendar.current
            let now = Date()
            do {
                let runs = try await runs(now: now)
                // The second entry starts the new day, and maybe a new year, without a refresh.
                let midnight = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: now)!)
                completion(Timeline(
                    entries: [DistanceEntry(date: now, runs: runs), DistanceEntry(date: midnight, runs: runs)],
                    policy: .after(now.addingTimeInterval(60 * 60))))
            } catch {
                completion(Timeline(
                    entries: [DistanceEntry(date: now, runs: nil)],
                    policy: .after(now.addingTimeInterval(15 * 60))))
            }
        }
    }

    private func runs(now: Date) async throws -> [Run] {
        try await HealthQuery.workouts(from: HKHealthStore(), now: now, calendar: .current).map(Run.init)
    }
}

#Preview(as: .systemSmall) {
    DistanceWidget()
} timeline: {
    DistanceEntry.demo
    DistanceEntry(date: .now, runs: nil)
}
