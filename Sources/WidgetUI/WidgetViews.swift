import SwiftUI
import WidgetKit

// Views for the desktop widgets. They take everything as plain values (no
// WidgetKit environment) so the preview renderer can draw them too.

// MARK: - Building blocks

struct Eyebrow: View {
    let text: String
    var color: Color = .secondary

    init(_ text: String, color: Color = .secondary) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9.5, weight: .bold))
            .tracking(0.9)
            .foregroundStyle(color)
            .lineLimit(1)
    }
}

struct ProgressBar: View {
    let value: Double
    let tint: Color

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.09))
                Capsule()
                    .fill(tint)
                    .frame(width: max(4, g.size.width * value))
                    .widgetAccentable()
            }
        }
        .frame(height: 4)
    }
}

struct TintBar: View {
    let tint: Color
    var width: CGFloat = 3

    var body: some View {
        Capsule()
            .fill(tint)
            .frame(width: width)
            .widgetAccentable()
    }
}

private struct EmptyWidget: View {
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "calendar")
                .font(.system(size: compact ? 18 : 22, weight: .light))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Text("No classes yet")
                .font(.system(size: compact ? 14 : 16, weight: .semibold))
            Text("Open Timetable to add your schedule.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Hero (now / next)

/// The featured class: what's on now, or what's next.
struct HeroBlock: View {
    let agenda: DayAgenda
    let hero: ClassOccurrence
    var titleSize: CGFloat = 19
    /// Keep the title under the label and push the progress bar to the bottom.
    var pinTitleTop = false

    private var live: Bool { hero.isLive(at: agenda.now) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Circle().fill(hero.tint).frame(width: 7, height: 7).widgetAccentable()
                Eyebrow(live ? "Now" : "Next", color: .primary.opacity(0.75))
                Spacer(minLength: 4)
                Text(live ? "\(Fmt.duration(hero.end.timeIntervalSince(agenda.now))) left"
                          : Fmt.whenLabel(hero, now: agenda.now))
                    .font(.system(size: 10.5, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if pinTitleTop {
                Spacer().frame(height: 12)
            } else {
                Spacer(minLength: 6)
            }

            Text(hero.name)
                .font(.system(size: titleSize, weight: .semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Text(Fmt.range(hero.start, hero.end))
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.top, 3)
            if !hero.room.isEmpty {
                Text(hero.room)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if pinTitleTop { Spacer(minLength: 8) }

            if live {
                ProgressBar(value: hero.progress(at: agenda.now), tint: hero.tint)
                    .padding(.top, 10)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Up Next (small / medium)

struct UpNextSmallView: View {
    let agenda: DayAgenda

    var body: some View {
        if let hero = agenda.hero {
            VStack(alignment: .leading, spacing: 0) {
                HeroBlock(agenda: agenda, hero: hero)
                Spacer(minLength: 8)
                ThenRow(next: agenda.afterHero, now: agenda.now)
            }
        } else {
            EmptyWidget(compact: true)
        }
    }
}

private struct ThenRow: View {
    let next: ClassOccurrence?
    let now: Date

    var body: some View {
        HStack(spacing: 5) {
            if let next {
                Text("Then")
                    .foregroundStyle(.secondary)
                Text(next.name)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text(Calendar.current.isDate(next.start, inSameDayAs: now)
                     ? Fmt.time(next.start)
                     : Weekday.shortName(Weekday.iso(of: next.start)))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            } else {
                Text("Nothing after this").foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
        }
        .font(.system(size: 11))
        .padding(.top, 8)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1)
        }
    }
}

struct UpNextMediumView: View {
    let agenda: DayAgenda

    var body: some View {
        if let hero = agenda.hero {
            HStack(alignment: .top, spacing: 16) {
                HeroBlock(agenda: agenda, hero: hero, titleSize: 20, pinTitleTop: true)
                    .frame(maxHeight: .infinity, alignment: .top)

                Rectangle()
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: 1)

                LaterList(agenda: agenda, hero: hero)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        } else {
            EmptyWidget()
        }
    }
}

/// The rest of the featured class's day.
private struct LaterList: View {
    let agenda: DayAgenda
    let hero: ClassOccurrence
    var limit = 3

    var body: some View {
        let cal = Calendar.current
        let rest = agenda.upcoming.filter { $0.id != hero.id && cal.isDate($0.start, inSameDayAs: hero.start) }
        let heroIsToday = cal.isDate(hero.start, inSameDayAs: agenda.now)

        VStack(alignment: .leading, spacing: 7) {
            Eyebrow(heroIsToday ? "Later today" : "Later \(Weekday.name(Weekday.iso(of: hero.start)))")
            if rest.isEmpty {
                Text("That’s the last class.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                if let following = agenda.upcoming.first(where: { $0.id != hero.id && !cal.isDate($0.start, inSameDayAs: hero.start) }) {
                    Spacer(minLength: 0)
                    Eyebrow(Fmt.whenLabel(following, now: agenda.now), color: .secondary)
                    AgendaRow(occurrence: following)
                }
            } else {
                ForEach(rest.prefix(limit)) { AgendaRow(occurrence: $0) }
                if rest.count > limit {
                    Text("+\(rest.count - limit) more")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}

struct AgendaRow: View {
    let occurrence: ClassOccurrence

    var body: some View {
        HStack(spacing: 8) {
            TintBar(tint: occurrence.tint)
            VStack(alignment: .leading, spacing: 1) {
                Text(occurrence.name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
                Text(occurrence.room.isEmpty
                     ? Fmt.time(occurrence.start)
                     : "\(Fmt.time(occurrence.start)) · \(occurrence.room)")
                    .font(.system(size: 10.5))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .frame(height: 30)
    }
}

// MARK: - Today (large)

struct TodayView: View {
    let agenda: DayAgenda
    var maxRows = 6

    var body: some View {
        let cal = Calendar.current
        let showingToday = !agenda.isDoneForToday || agenda.hero == nil
        let day = showingToday ? agenda.now : (agenda.hero?.start ?? agenda.now)
        let list = showingToday ? agenda.today : agenda.upcoming.filter { cal.isDate($0.start, inSameDayAs: day) }
        let remaining = list.filter { $0.end > agenda.now }.count

        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(showingToday ? Weekday.name(Weekday.iso(of: day)) : dayTitle(day))
                    .font(.system(size: 22, weight: .bold))
                Text(day.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                if !list.isEmpty {
                    Text(showingToday ? "\(remaining) of \(list.count) left" : "\(list.count) classes")
                        .font(.system(size: 10.5, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.primary.opacity(0.07)))
                }
            }

            if !showingToday {
                Text("You’re done for today.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }

            Spacer(minLength: 12).frame(maxHeight: 14)

            if list.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("No classes today")
                        .font(.system(size: 15, weight: .semibold))
                    if let next = agenda.next {
                        Text("Next: \(next.name), \(Fmt.startsLabel(next, now: agenda.now))")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Open Timetable to add your schedule.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(visibleRows(list)) { occ in
                        if occ.id == agenda.hero?.id {
                            FeaturedRow(occurrence: occ, now: agenda.now)
                        } else {
                            TimelineRow(occurrence: occ, isPast: occ.end <= agenda.now)
                        }
                    }
                    if list.count > maxRows {
                        Text("+\(list.count - maxRows) more")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.tertiary)
                            .padding(.leading, 70)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    /// Keeps the featured class visible when the day has more classes than fit.
    private func visibleRows(_ list: [ClassOccurrence]) -> [ClassOccurrence] {
        guard list.count > maxRows else { return list }
        let heroIndex = list.firstIndex { $0.id == agenda.hero?.id } ?? 0
        let start = max(0, min(heroIndex - 1, list.count - maxRows))
        return Array(list[start..<(start + maxRows)])
    }

    private func dayTitle(_ day: Date) -> String {
        let cal = Calendar.current
        if let t = cal.date(byAdding: .day, value: 1, to: agenda.now), cal.isDate(day, inSameDayAs: t) {
            return "Tomorrow"
        }
        return Weekday.name(Weekday.iso(of: day))
    }
}

private struct TimelineRow: View {
    let occurrence: ClassOccurrence
    let isPast: Bool

    var body: some View {
        HStack(spacing: 10) {
            Text(Fmt.time(occurrence.start))
                .font(.system(size: 11, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 60, alignment: .trailing)
            TintBar(tint: occurrence.tint)
            VStack(alignment: .leading, spacing: 0) {
                Text(occurrence.name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
                if !occurrence.room.isEmpty {
                    Text(occurrence.room)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            Text(Fmt.duration(occurrence.end.timeIntervalSince(occurrence.start)))
                .font(.system(size: 10.5))
                .monospacedDigit()
                .foregroundStyle(.tertiary)
        }
        .frame(height: 30)
        .opacity(isPast ? 0.38 : 1)
    }
}

private struct FeaturedRow: View {
    let occurrence: ClassOccurrence
    let now: Date

    var body: some View {
        let live = occurrence.isLive(at: now)
        HStack(alignment: .top, spacing: 10) {
            Text(Fmt.time(occurrence.start))
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .frame(width: 60, alignment: .trailing)
                .padding(.top, 11)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Eyebrow(live ? "Now" : "Next", color: occurrence.tint)
                    Spacer(minLength: 4)
                    Text(live ? "\(Fmt.duration(occurrence.end.timeIntervalSince(now))) left"
                              : Fmt.whenLabel(occurrence, now: now))
                        .font(.system(size: 10.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Text(occurrence.name)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)
                    .padding(.top, 3)
                Text(occurrence.room.isEmpty
                     ? Fmt.range(occurrence.start, occurrence.end)
                     : "\(Fmt.range(occurrence.start, occurrence.end)) · \(occurrence.room)")
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.top, 1)
                if live {
                    ProgressBar(value: occurrence.progress(at: now), tint: occurrence.tint)
                        .padding(.top, 8)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(occurrence.tint.opacity(0.13))
            )
        }
    }
}

// MARK: - Week (large / extra large)

struct WeekWidgetView: View {
    let timetable: Timetable
    let now: Date

    var body: some View {
        let days = timetable.visibleWeekdays
        let today = Weekday.iso(of: now)
        let range = weekRange
        let total = timetable.slots.count

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("This Week")
                    .font(.system(size: 17, weight: .bold))
                Spacer()
                Text("\(total) \(total == 1 ? "class" : "classes")")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            if total == 0 {
                EmptyWidget()
            } else {
                HStack(alignment: .top, spacing: 5) {
                    ForEach(days, id: \.self) { day in
                        WeekDayColumn(
                            timetable: timetable,
                            weekday: day,
                            today: today,
                            now: now,
                            range: range,
                            // On a day off (e.g. a hidden weekend) show the coming week undimmed.
                            dimPast: days.contains(today)
                        )
                    }
                }
            }
        }
    }

    /// The span of the week's classes, in minutes, rounded to whole hours.
    private var weekRange: ClosedRange<Int> {
        let starts = timetable.slots.map(\.start)
        let ends = timetable.slots.map(\.end)
        let lo = ((starts.min() ?? 8 * 60) / 60) * 60
        let hi = Int((Double(ends.max() ?? 17 * 60) / 60).rounded(.up)) * 60
        return lo...max(lo + 60, hi)
    }
}

private struct WeekDayColumn: View {
    let timetable: Timetable
    let weekday: Int
    let today: Int
    let now: Date
    let range: ClosedRange<Int>
    let dimPast: Bool

    var body: some View {
        let isToday = weekday == today
        let slots = timetable.slots.filter { $0.weekday == weekday }.sorted { $0.start < $1.start }
        let nowMinute = Minutes.of(now)
        let span = CGFloat(range.upperBound - range.lowerBound)

        VStack(spacing: 6) {
            Text(Weekday.shortName(weekday).uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(isToday ? Color.white : Color.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background {
                    if isToday { Capsule().fill(WeekColors.today).widgetAccentable() }
                }

            GeometryReader { g in
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.primary.opacity(isToday ? 0.06 : 0.035))

                    ForEach(slots) { slot in
                        if let subject = timetable.subject(slot.subjectID) {
                            let y = CGFloat(slot.start - range.lowerBound) / span * g.size.height
                            let h = max(6, CGFloat(slot.end - slot.start) / span * g.size.height - 2)
                            let past = dimPast && (weekday < today || (isToday && slot.end <= nowMinute))

                            WeekBlock(subject: subject, height: h)
                                .frame(width: g.size.width - 4, height: h)
                                .offset(x: 2, y: y + 1)
                                .opacity(past ? 0.4 : 1)
                        }
                    }

                    if isToday, range.contains(nowMinute) {
                        Rectangle()
                            .fill(WeekColors.today)
                            .frame(height: 1.5)
                            .offset(y: CGFloat(nowMinute - range.lowerBound) / span * g.size.height)
                            .widgetAccentable()
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct WeekBlock: View {
    let subject: Subject
    let height: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(subject.tint.opacity(0.22))
            .overlay(alignment: .leading) {
                Rectangle().fill(subject.tint).frame(width: 2.5).widgetAccentable()
            }
            .overlay(alignment: .topLeading) {
                if height >= 18 {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                    .font(.system(size: 9, weight: .semibold))
                    .padding(.leading, 6)
                    .padding(.trailing, 2)
                    .padding(.top, 3)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }

    /// Splits the name at a word boundary (never mid-word) for narrow columns.
    private var lines: [String] {
        let words = subject.name.split(separator: " ").map(String.init)
        guard height >= 30, words.count > 1 else { return [subject.name] }
        return [words[0], words.dropFirst().joined(separator: " ")]
    }
}

enum WeekColors {
    static let today = Color(red: 0.93, green: 0.31, blue: 0.27)
}
