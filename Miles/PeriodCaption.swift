import SwiftUI

/// Names the period shown, under the large title. For a month or year it opens a menu of earlier ones.
struct PeriodCaption: View {
    let span: Span
    /// The years or months to choose from, newest first.
    let starts: [Date]
    let now: Date
    let calendar: Calendar
    @Binding var period: Date?

    var body: some View {
        if span == .past12 {
            // A button that does nothing, so the title area is as tall as it is with a menu.
            Button {} label: { caption }
                .tint(.secondary)
                .allowsHitTesting(false)
                .accessibilityRemoveTraits(.isButton)
        } else {
            Menu {
                choices
            } label: {
                HStack(spacing: 4) {
                    caption
                    Image(systemName: "chevron.up.chevron.down")
                        .imageScale(.small)
                }
                // Wider than the words, for an easy tap.
                .frame(minWidth: 120, alignment: .leading)
                .contentShape(Rectangle())
            }
            .menuOrder(.fixed)
            .tint(.secondary)
        }
    }

    private var caption: some View {
        Text(Format.dates(span, now: now, calendar: calendar, in: period))
            .foregroundStyle(.secondary)
            // A comfortable tap area, and the same height with or without a menu.
            .frame(minHeight: 44)
    }

    @ViewBuilder private var choices: some View {
        if span == .year {
            picker(starts) { Format.dates(.year, now: now, calendar: calendar, in: $0) }
        } else {
            let thisYear = calendar.component(.year, from: now)
            let years = Dictionary(grouping: starts) { calendar.component(.year, from: $0) }
            picker(years[thisYear] ?? [], title: monthName)
            ForEach(years.keys.filter { $0 != thisYear }.sorted(by: >), id: \.self) { year in
                Menu(String(year)) {
                    picker(years[year]!, title: monthName)
                }
            }
        }
    }

    /// An inline picker, which puts a checkmark on the current choice.
    private func picker(_ starts: [Date], title: @escaping (Date) -> String) -> some View {
        Picker("", selection: selection) {
            ForEach(starts, id: \.self) { Text(title($0)).tag($0) }
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }

    private func monthName(_ date: Date) -> String {
        calendar.standaloneMonthSymbols[calendar.component(.month, from: date) - 1]
    }

    /// The start of the period shown.
    private var selection: Binding<Date> {
        Binding {
            Periods(span, now: now, calendar: calendar, in: period).current.lowerBound
        } set: { start in
            // Nil follows the current period into a new month or year. An earlier one is kept
            // as a date inside it, which a change of time zone can't move out of it.
            let current = Periods(span, now: now, calendar: calendar).current.lowerBound
            period = start == current ? nil : calendar.date(byAdding: .day, value: 14, to: start)
        }
    }
}
