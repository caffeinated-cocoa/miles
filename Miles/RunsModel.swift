import HealthKit
import SwiftUI
import WidgetKit

/// The runs in memory: those of the current periods, and of each earlier one that has been picked.
@MainActor @Observable
final class RunsModel {
    /// An earlier year or month that needs runs of its own.
    private struct Earlier: Hashable {
        let dates: Range<Date>
    }

    /// The current periods' runs. Nil until a query succeeds.
    private var recent: [Run]?
    /// Whether the last query for them failed.
    private var recentFailed = false
    private var earlier: [Earlier: [Run]] = [:]
    private var failedEarlier: Set<Earlier> = []
    private var loadingEarlier: Set<Earlier> = []
    /// The earlier period on screen, which each refresh reads again.
    private var shown: Earlier?
    /// When the first run started.
    private var oldest: Date?

    /// Health has no running workouts at all.
    private(set) var noRuns = false
    private(set) var now: Date
    /// The start of every year and month from the first run to now, newest first.
    private(set) var years: [Date] = []
    private(set) var months: [Date] = []

    private let options: LaunchOptions
    private var refreshing = false
    private static let store = HKHealthStore()

    init(options: LaunchOptions) {
        self.options = options
        now = options.now ?? Date()
        if options.demo { loadDemo() }
        listPeriods()
    }

    /// The runs to calculate a time range from, or nil while they aren't loaded.
    func runs(_ span: Span, in period: Date?) -> [Run]? {
        guard let key = key(span, period) else { return recent }
        return earlier[key]
    }

    /// Whether there is nothing to show for a time range because reading it failed.
    func failed(_ span: Span, in period: Date?) -> Bool {
        guard let key = key(span, period) else { return recent == nil && recentFailed }
        return earlier[key] == nil && failedEarlier.contains(key)
    }

    /// Called with what is on screen. An earlier period is read the first time it is picked.
    func show(_ span: Span, in period: Date?) {
        shown = key(span, period)
        if let shown, earlier[shown] == nil { Task { await load(shown) } }
    }

    func refresh() async {
        if options.demo {
            now = options.now ?? Date()
            loadDemo()
            listPeriods()
            return
        }
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        let date = Date()
        do {
            let (first, runs) = try await load(now: date, findingOldest: oldest == nil)
            // Animate from what is on screen, or fade in over the placeholder.
            withAnimation {
                now = date
                oldest = oldest ?? first
                noRuns = oldest == nil
                recent = runs
                recentFailed = false
                listPeriods()
            }
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Health query failed: \(error)")
            now = date
            recentFailed = true
            listPeriods()
        }
        if let shown { await load(shown) }
    }

    /// Nil if the current periods' runs cover it.
    private func key(_ span: Span, _ period: Date?) -> Earlier? {
        guard !options.demo, let period, span != .past12 else { return nil }
        let dates = Periods(span, now: now, calendar: .current, in: period).needed(calendar: .current)
        return dates.lowerBound < Periods.earliestStart(now: now, calendar: .current) ? Earlier(dates: dates) : nil
    }

    /// The result is kept under its own period, so a late one can't show under another.
    /// A failure keeps what was loaded before, and the next refresh or pick tries again.
    private func load(_ period: Earlier) async {
        guard loadingEarlier.insert(period).inserted else { return }
        defer { loadingEarlier.remove(period) }
        failedEarlier.remove(period)
        do {
            let runs = try await load(period.dates)
            if runs != earlier[period] {
                withAnimation { earlier[period] = runs }
            }
        } catch {
            print("Earlier Health query failed: \(error)")
            failedEarlier.insert(period)
        }
    }

    private func loadDemo() {
        recent = DemoRuns.make(now: now, calendar: .current)
        oldest = recent?.first?.start
    }

    private func listPeriods() {
        let years = Periods.available(.year, oldest: oldest, now: now, calendar: .current)
        let months = Periods.available(.month, oldest: oldest, now: now, calendar: .current)
        if years != self.years { self.years = years }
        if months != self.months { self.months = months }
    }

    private nonisolated func load(now: Date, findingOldest: Bool) async throws -> (Date?, [Run]) {
        if options.failHealth { throw HKError(.errorDatabaseInaccessible) }
        let store = await Self.store
        try await store.requestAuthorization(toShare: [], read: HealthQuery.readTypes)
        async let first = findingOldest ? HealthQuery.oldestWorkout(from: store)?.startDate : nil
        async let workouts = HealthQuery.workouts(from: store, now: now, calendar: .current)
        let found = try await workouts
        let runs = found.map(Run.init)
        #if DEBUG
        Self.log(found, runs, now: now)
        #endif
        return (try await first, runs)
    }

    private nonisolated func load(_ dates: Range<Date>) async throws -> [Run] {
        if options.failHealth { throw HKError(.errorDatabaseInaccessible) }
        let store = await Self.store
        return try await HealthQuery.workouts(from: store, in: dates).map(Run.init)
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
