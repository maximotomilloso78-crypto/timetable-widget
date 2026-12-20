import SwiftUI
import WidgetKit

@main
struct TimetableWidgets: WidgetBundle {
    var body: some Widget {
        UpNextWidget()
        TodayWidget()
        WeekWidget()
    }
}

// MARK: - Timeline

struct TimetableEntry: TimelineEntry {
    let date: Date
    let timetable: Timetable

    var agenda: DayAgenda { DayAgenda(timetable: timetable, now: date) }
}

struct TimetableProvider: TimelineProvider {
    func placeholder(in context: Context) -> TimetableEntry {
        TimetableEntry(date: Date(), timetable: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (TimetableEntry) -> Void) {
        let saved = TimetableStore.load()
        // The widget gallery shows the sample week until you've added classes.
        let timetable = (saved == nil || saved!.isEmpty) && context.isPreview ? .sample : (saved ?? Timetable())
        completion(TimetableEntry(date: Date(), timetable: timetable))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TimetableEntry>) -> Void) {
        let timetable = TimetableStore.load() ?? Timetable()
        let cal = Calendar.current
        let now = Date()
        let minute = cal.dateInterval(of: .minute, for: now)?.start ?? now
        let horizon = minute.addingTimeInterval(2 * 24 * 3600)

        var dates: Set<Date> = [minute]
        // One entry a minute for the next hour keeps countdowns and progress bars fresh, but only
        // while something on the widgets changes by the minute (not at night or on days off).
        for i in 1..<60 {
            let date = minute.addingTimeInterval(Double(i) * 60)
            if timetable.changesEveryMinute(at: date, calendar: cal) { dates.insert(date) }
        }
        // Plus every class boundary and midnight for the next two days.
        for occ in timetable.occurrences(from: now, days: 3) {
            dates.insert(occ.start)
            dates.insert(occ.end)
        }
        for d in 1...2 {
            if let midnight = cal.date(byAdding: .day, value: d, to: cal.startOfDay(for: now)) {
                dates.insert(midnight)
            }
        }

        let entries = dates
            .filter { $0 >= minute && $0 <= horizon }
            .sorted()
            .map { TimetableEntry(date: $0, timetable: timetable) }

        completion(Timeline(entries: entries, policy: .after(minute.addingTimeInterval(3600))))
    }
}

// MARK: - Widgets

struct UpNextWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "UpNext", provider: TimetableProvider()) { entry in
            UpNextEntryView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Up Next")
        .description("The class you’re in now and what’s coming next.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct UpNextEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TimetableEntry

    var body: some View {
        switch family {
        case .systemMedium: UpNextMediumView(agenda: entry.agenda)
        default: UpNextSmallView(agenda: entry.agenda)
        }
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Today", provider: TimetableProvider()) { entry in
            TodayView(agenda: entry.agenda)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Today")
        .description("Your whole day at a glance, with the current class highlighted.")
        .supportedFamilies([.systemLarge])
    }
}

struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Week", provider: TimetableProvider()) { entry in
            WeekWidgetView(timetable: entry.timetable, now: entry.date)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Week")
        .description("Your weekly timetable as a minimal grid.")
        .supportedFamilies([.systemLarge, .systemExtraLarge])
    }
}
