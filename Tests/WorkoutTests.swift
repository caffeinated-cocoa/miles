import HealthKit
import Testing

struct WorkoutTests {
    let start = date(2026, 3, 3, 7)

    func workout(meters: Double?, climbed: Double?, indoor: Bool? = nil, events: [HKWorkoutEvent] = []) -> HKWorkout {
        var metadata: [String: Any] = [:]
        if let climbed { metadata[HKMetadataKeyElevationAscended] = HKQuantity(unit: .meter(), doubleValue: climbed) }
        if let indoor { metadata[HKMetadataKeyIndoorWorkout] = indoor }
        return HKWorkout(
            activityType: .running, start: start, end: start.addingTimeInterval(3600), workoutEvents: events,
            totalEnergyBurned: nil,
            totalDistance: meters.map { HKQuantity(unit: .meter(), doubleValue: $0) },
            metadata: metadata)
    }

    @Test(arguments: [true, false, nil] as [Bool?]) func indoorAndOutdoorMapTheSame(indoor: Bool?) {
        let run = Run(workout(meters: 1609.344, climbed: nil, indoor: indoor))
        #expect(close(run.miles, 1))
        #expect(run.feet == 0)
        #expect(run.seconds == 3600)
    }

    @Test func conversions() {
        let source = workout(meters: 16_093.44, climbed: 304.8)
        let run = Run(source)
        #expect(run.id == source.uuid)
        #expect(run.start == start)
        #expect(close(run.miles, 10))
        #expect(close(run.feet, 1000))
        #expect(run.seconds == 3600)
    }

    @Test func pausesAreExcluded() {
        func event(_ type: HKWorkoutEventType, _ offset: Double) -> HKWorkoutEvent {
            HKWorkoutEvent(type: type, dateInterval: .init(start: start.addingTimeInterval(offset), duration: 0),
                           metadata: nil)
        }
        let run = Run(workout(meters: 1000, climbed: nil, events: [event(.pause, 600), event(.resume, 900)]))
        #expect(run.seconds == 3300)
    }

    @Test func missingDistanceAndElevation() {
        let run = Run(workout(meters: nil, climbed: nil))
        #expect(run.miles == 0)
        #expect(run.feet == 0)
        #expect(run.seconds == 3600)
    }
}
