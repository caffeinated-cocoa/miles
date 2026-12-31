import HealthKit
import SwiftUI
import WidgetKit

/// The runs in memory.
@MainActor @Observable
final class RunsModel {
    /// Nil until a query succeeds.
    private(set) var runs: [Run]?
    /// Whether the last query failed.
    private(set) var failed = false
    private(set) var now: Date

    private let options: LaunchOptions
    private var loading = false
    private static let store = HKHealthStore()

    init(options: LaunchOptions) {
        self.options = options
        now = options.now ?? Date()
        if options.demo { runs = DemoRuns.make(now: now, calendar: .current) }
    }

    func refresh() async {
        let date = options.now ?? Date()
        if options.demo {
            now = date
            runs = DemoRuns.make(now: date, calendar: .current)
            return
        }
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let loaded = try await load(now: date)
            withAnimation {
                now = date
                runs = loaded
                failed = false
            }
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Health query failed: \(error)")
            now = date
            failed = true
        }
    }

    private nonisolated func load(now: Date) async throws -> [Run] {
        if options.failHealth { throw HKError(.errorDatabaseInaccessible) }
        let store = await Self.store
        try await store.requestAuthorization(toShare: [], read: HealthQuery.readTypes)
        let workouts = try await HealthQuery.workouts(from: store, now: now, calendar: .current)
        let runs = workouts.map(Run.init)
        #if DEBUG
        Self.log(workouts, runs, now: now)
        #endif
        return runs
    }

    #if DEBUG
    /// Totals and gaps for checking against the Fitness app, read in Xcode.
    private nonisolated static func log(_ workouts: [HKWorkout], _ runs: [Run], now: Date) {
        for span in Span.allCases {
            let totals = Metric.allCases.map { metric in
                let stat = Stat(metric, span, runs: runs, now: now, calendar: .current)
                return "\(metric.title) \(Format.value(stat.value, metric, span: span))"
            }
            print("\(span.title): \(totals.joined(separator: ", "))")
        }
        print("Runs: \(runs.count)")
        for (source, group) in Dictionary(grouping: workouts, by: \.sourceRevision.source.name) {
            let indoor = group.count { $0.metadata?[HKMetadataKeyIndoorWorkout] as? Bool == true }
            let noDistance = group.count { $0.runDistance == nil }
            let noElevation = group.count { $0.metadata?[HKMetadataKeyElevationAscended] == nil }
            print("\(source): \(indoor) indoor, \(group.count - indoor) outdoor, "
                + "\(noDistance) missing distance, \(noElevation) missing elevation")
        }
    }
    #endif
}
