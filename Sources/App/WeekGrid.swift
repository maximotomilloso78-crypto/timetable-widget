import SwiftUI

/// The weekly timetable grid: days as columns, hours as rows, classes as blocks.
/// Depends only on the shared model so it can also be rendered to an image.
struct WeekGrid: View {
    var timetable: Timetable
    var now: Date
    var scrollable = true
    var minHourHeight: CGFloat = 54
    var onSelect: (ClassSlot) -> Void = { _ in }
    var onCreate: (_ weekday: Int, _ minute: Int) -> Void = { _, _ in }
    var onDuplicate: (ClassSlot) -> Void = { _ in }
    var onDelete: (ClassSlot) -> Void = { _ in }

    static let gutter: CGFloat = 58
    static let headerHeight: CGFloat = 40
    static let nowRed = Color(red: 0.93, green: 0.31, blue: 0.27)

    var body: some View {
        let days = timetable.visibleWeekdays
        let range = timetable.hourRange
        let hours = range.end - range.start
        let today = Weekday.iso(of: now)

        GeometryReader { geo in
            let fit = (geo.size.height - Self.headerHeight - 24) / CGFloat(hours)
            let hourHeight = max(minHourHeight, fit)
            let gridHeight = CGFloat(hours) * hourHeight

            VStack(spacing: 0) {
                header(days: days, today: today)
                Divider().opacity(0.6)
                scrollWrap {
                    HStack(alignment: .top, spacing: 0) {
                        HourGutter(start: range.start, end: range.end, hourHeight: hourHeight)
                            .frame(width: Self.gutter, height: gridHeight)
                        ForEach(days, id: \.self) { day in
                            DayColumn(
                                weekday: day,
                                timetable: timetable,
                                startHour: range.start,
                                hours: hours,
                                hourHeight: hourHeight,
                                now: now,
                                isToday: day == today,
                                onSelect: onSelect,
                                onCreate: onCreate,
                                onDuplicate: onDuplicate,
                                onDelete: onDelete
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: gridHeight)
                        }
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 12)
                    .padding(.trailing, 12)
                }
            }
        }
    }

    @ViewBuilder
    private func scrollWrap<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if scrollable {
            ScrollView(.vertical) { content() }
        } else {
            content()
        }
    }

    private func header(days: [Int], today: Int) -> some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: Self.gutter)
            ForEach(days, id: \.self) { day in
                let isToday = day == today
                Text(Weekday.shortName(day).uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(isToday ? Color.white : Color.secondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background {
                        if isToday { Capsule().fill(Self.nowRed) }
                    }
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.trailing, 12)
        .frame(height: Self.headerHeight)
    }
}

// MARK: - Hour labels

private struct HourGutter: View {
    let start: Int
    let end: Int
    let hourHeight: CGFloat

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ForEach(start...end, id: \.self) { hour in
                Text(label(hour))
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
                    .padding(.trailing, 10)
                    .offset(y: CGFloat(hour - start) * hourHeight - 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }

    private func label(_ hour: Int) -> String {
        Minutes.date((hour % 24) * 60, on: Date()).formatted(.dateTime.hour())
    }
}

// MARK: - Day column

private struct DayColumn: View {
    let weekday: Int
    let timetable: Timetable
    let startHour: Int
    let hours: Int
    let hourHeight: CGFloat
    let now: Date
    let isToday: Bool
    let onSelect: (ClassSlot) -> Void
    let onCreate: (Int, Int) -> Void
    let onDuplicate: (ClassSlot) -> Void
    let onDelete: (ClassSlot) -> Void

    var body: some View {
        let laidOut = BlockLayout.layout(timetable.slots.filter { $0.weekday == weekday && $0.end > $0.start })
        let nowMinute = Minutes.of(now)

        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                // Hour lines + tap target for creating classes.
                Canvas { ctx, size in
                    for i in 0...hours {
                        let y = CGFloat(i) * hourHeight
                        var p = Path()
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: size.width, y: y))
                        ctx.stroke(p, with: .color(.primary.opacity(0.07)), lineWidth: 1)
                    }
                    var v = Path()
                    v.move(to: .zero)
                    v.addLine(to: CGPoint(x: 0, y: size.height))
                    ctx.stroke(v, with: .color(.primary.opacity(0.07)), lineWidth: 1)
                }
                .background(isToday ? WeekGrid.nowRed.opacity(0.03) : Color.clear)
                .contentShape(Rectangle())
                .gesture(
                    SpatialTapGesture(count: 2).onEnded { value in
                        let raw = startHour * 60 + Int(value.location.y / hourHeight * 60)
                        let snapped = (raw / 15) * 15
                        onCreate(weekday, max(0, min(snapped, 23 * 60)))
                    }
                )

                ForEach(laidOut, id: \.slot.id) { item in
                    if let subject = timetable.subject(item.slot.subjectID) {
                        let laneWidth = (geo.size.width - 8) / CGFloat(item.lanes)
                        let y = CGFloat(item.slot.start - startHour * 60) / 60 * hourHeight
                        let h = max(20, CGFloat(item.slot.end - item.slot.start) / 60 * hourHeight)
                        let live = isToday && item.slot.start <= nowMinute && nowMinute < item.slot.end

                        ClassBlock(subject: subject, slot: item.slot, isLive: live, height: h - 3)
                            .frame(width: max(0, laneWidth - 3), height: h - 3)
                            .offset(x: 5 + CGFloat(item.lane) * laneWidth, y: y + 1.5)
                            .onTapGesture { onSelect(item.slot) }
                            .contextMenu {
                                Button("Edit…") { onSelect(item.slot) }
                                Button("Duplicate…") { onDuplicate(item.slot) }
                                Divider()
                                Button("Delete", role: .destructive) { onDelete(item.slot) }
                            }
                    }
                }

                if isToday {
                    let y = CGFloat(nowMinute - startHour * 60) / 60 * hourHeight
                    if y >= 0 && y <= CGFloat(hours) * hourHeight {
                        NowLine()
                            .frame(width: geo.size.width)
                            .offset(y: y - 4)
                            .allowsHitTesting(false)
                    }
                }
            }
        }
    }
}

private struct NowLine: View {
    var body: some View {
        HStack(spacing: 0) {
            Circle().fill(WeekGrid.nowRed).frame(width: 8, height: 8)
            Rectangle().fill(WeekGrid.nowRed).frame(height: 1.5)
        }
        .offset(x: -4)
    }
}

// MARK: - Class block

private struct ClassBlock: View {
    let subject: Subject
    let slot: ClassSlot
    let isLive: Bool
    let height: CGFloat
    @State private var hovering = false

    var body: some View {
        let tint = subject.tint
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)

        VStack(alignment: .leading, spacing: 1) {
            Text(subject.name)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(height > 64 ? 2 : 1)
            if height > 34 {
                Text(Minutes.rangeLabel(slot.start, slot.end))
                    .font(.system(size: 10.5))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if height > 52, !slot.room.isEmpty {
                Text(slot.room)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .padding(.vertical, height > 34 ? 6 : 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(shape.fill(tint.opacity(hovering ? 0.26 : 0.17)))
        .overlay(alignment: .leading) {
            Capsule()
                .fill(tint)
                .frame(width: 3)
                .padding(.vertical, 6)
                .padding(.leading, 5)
        }
        .overlay {
            if isLive { shape.strokeBorder(tint, lineWidth: 1.5) }
        }
        .clipShape(shape)
        .contentShape(shape)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .help("\(subject.name) · \(Minutes.rangeLabel(slot.start, slot.end))\(slot.room.isEmpty ? "" : " · \(slot.room)")")
    }
}

// MARK: - Overlap layout

enum BlockLayout {
    struct Item {
        let slot: ClassSlot
        let lane: Int
        let lanes: Int
    }

    /// Places overlapping classes side by side.
    static func layout(_ slots: [ClassSlot]) -> [Item] {
        let sorted = slots.sorted { ($0.start, $0.end) < ($1.start, $1.end) }
        var result: [Item] = []
        var cluster: [(ClassSlot, Int)] = []
        var laneEnds: [Int] = []
        var clusterEnd = Int.min

        func flush() {
            let n = max(1, laneEnds.count)
            result += cluster.map { Item(slot: $0.0, lane: $0.1, lanes: n) }
            cluster.removeAll()
            laneEnds.removeAll()
        }

        for slot in sorted {
            if !cluster.isEmpty && slot.start >= clusterEnd { flush() }
            if let lane = laneEnds.firstIndex(where: { $0 <= slot.start }) {
                laneEnds[lane] = slot.end
                cluster.append((slot, lane))
            } else {
                laneEnds.append(slot.end)
                cluster.append((slot, laneEnds.count - 1))
            }
            clusterEnd = max(clusterEnd, slot.end)
        }
        flush()
        return result
    }
}
