import HealthKit

enum HealthQuery {
    static let readTypes: Set<HKObjectType> = [.workoutType(), HKQuantityType(.distanceWalkingRunning)]

    /// Running workouts for every current period.
    static func workouts(from store: HKHealthStore, now: Date, calendar: Calendar) async throws -> [HKWorkout] {
        try await workouts(from: store, matching: HKQuery.predicateForSamples(
            withStart: Periods.earliestStart(now: now, calendar: calendar), end: nil, options: .strictStartDate))
    }

    /// Running workouts that start in `dates`, for an earlier period.
    static func workouts(from store: HKHealthStore, in dates: Range<Date>) async throws -> [HKWorkout] {
        try await workouts(from: store, matching: HKQuery.predicateForSamples(
            withStart: dates.lowerBound, end: dates.upperBound, options: .strictStartDate))
    }

    /// The first running workout there is, which is where the lists of years and months begin.
    static func oldestWorkout(from store: HKHealthStore) async throws -> HKWorkout? {
        try await workouts(from: store, matching: nil, limit: 1).first
    }

    private static func workouts(
        from store: HKHealthStore, matching dates: NSPredicate?, limit: Int? = nil
    ) async throws -> [HKWorkout] {
        let running = HKQuery.predicateForWorkouts(with: .running)
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [running] + (dates.map { [$0] } ?? []))
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(predicate)], sortDescriptors: [SortDescriptor(\.startDate)], limit: limit)
        return try await descriptor.result(for: store)
    }
}

extension Run {
    init(_ workout: HKWorkout) {
        let climbed = workout.metadata?[HKMetadataKeyElevationAscended] as? HKQuantity
        self.init(
            id: workout.uuid,
            start: workout.startDate,
            miles: workout.runDistance?.doubleValue(for: .mile()) ?? 0,
            feet: climbed?.doubleValue(for: .foot()) ?? 0,
            seconds: workout.duration)
    }
}

extension HKWorkout {
    var runDistance: HKQuantity? {
        statistics(for: HKQuantityType(.distanceWalkingRunning))?.sumQuantity() ?? totalDistance
    }
}
