import HealthKit

enum HealthQuery {
    static let readTypes: Set<HKObjectType> = [.workoutType(), HKQuantityType(.distanceWalkingRunning)]

    /// Running workouts back to the earliest previous period.
    static func workouts(from store: HKHealthStore, now: Date, calendar: Calendar) async throws -> [HKWorkout] {
        try await workouts(from: store, matching: HKQuery.predicateForSamples(
            withStart: Periods.earliestStart(now: now, calendar: calendar), end: nil, options: .strictStartDate))
    }

    /// Everything before that, for the earlier years and months. It can overlap a little.
    static func olderWorkouts(from store: HKHealthStore, before date: Date) async throws -> [HKWorkout] {
        try await workouts(from: store, matching: HKQuery.predicateForSamples(withStart: nil, end: date))
    }

    private static func workouts(from store: HKHealthStore, matching dates: NSPredicate) async throws -> [HKWorkout] {
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForWorkouts(with: .running), dates,
        ])
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(predicate)], sortDescriptors: [SortDescriptor(\.startDate)])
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
