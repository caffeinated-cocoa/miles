import Foundation

/// Made-up runs for `-demo`, the widget gallery and previews.
enum DemoRuns {
    /// Three years of runs up to `now`. A given day always gets the same run.
    static func make(now: Date, calendar: Calendar) -> [Run] {
        let today = calendar.startOfDay(for: now)
        let origin = calendar.date(from: DateComponents(year: 2000, month: 1, day: 1))!
        return (0...1100).reversed().compactMap { ago in
            let day = calendar.date(byAdding: .day, value: -ago, to: today)!
            let index = calendar.dateComponents([.day], from: origin, to: day).day!
            // Runs grow and speed up a little over the years, with a yearly swing.
            let years = Double(index) / 365.25
            let season = sin(years * 2 * .pi)
            guard noise(index, 1) < 0.48 + 0.12 * season + 0.012 * (years - 25) else { return nil }
            // A week off now and then.
            guard noise(index / 7, 6) > 0.05 else { return nil }
            // Easy runs, with some hard ones, some short slow ones and long Sundays.
            let kind = noise(index, 7)
            var miles = 3 + noise(index, 2) * 5 + season * 0.5 + (years - 25) * 0.15
            var pace = 545 - (years - 25) * 9 - season * 12 + noise(index, 3) * 80 - 40
            if calendar.component(.weekday, from: day) == 1 {
                miles += 4 + noise(index, 8) * 7
                pace += 25
            } else if kind < 0.16 {
                pace -= 85
            } else if kind < 0.30 {
                miles = 1 + noise(index, 2) * 2
                pace += 80
            }
            let start = calendar.date(byAdding: .hour, value: 7, to: day)!
            guard start <= now else { return nil }
            // Some runs are on a treadmill, more in winter, and climb nothing.
            let indoor = noise(index, 5) < 0.15 - 0.1 * season
            let feet = indoor ? 0 : miles * (25 + noise(index, 4) * 60)
            return Run(start: start, miles: miles, feet: feet, seconds: miles * pace)
        }
    }

    /// A repeatable value in 0..<1.
    private static func noise(_ index: Int, _ salt: Int) -> Double {
        var x = UInt64(bitPattern: Int64(index &* 31 &+ salt)) &+ 0x9E37_79B9_7F4A_7C15
        x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
        x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
        x ^= x >> 31
        return Double(x >> 11) / Double(1 << 53)
    }
}
