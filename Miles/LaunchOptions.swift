import SwiftUI

/// Launch arguments for demos and checks.
struct LaunchOptions {
    var demo = false
    var now: Date?
    var span = Span.year
    var colorScheme: ColorScheme?
    var failHealth = false

    init(_ arguments: [String] = ProcessInfo.processInfo.arguments, calendar: Calendar = .current) {
        func value(after name: String) -> String? {
            guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }

        demo = arguments.contains("-demo")
        if demo, let parts = value(after: "-now")?.split(separator: "-").compactMap({ Int($0) }), parts.count == 3 {
            now = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
        }
        span = value(after: "-span").flatMap(Span.init) ?? .year
        if arguments.contains("-preview-dark") { colorScheme = .dark }
        if arguments.contains("-preview-light") { colorScheme = .light }
        #if DEBUG
        failHealth = arguments.contains("-fail-health")
        #endif
    }
}
