import SwiftUI

/// A row of palette colors to pick from.
struct ColorSwatchPicker: View {
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Palette.swatches.indices, id: \.self) { i in
                Button {
                    selection = i
                } label: {
                    Circle()
                        .fill(Palette.color(i))
                        .frame(width: 18, height: 18)
                        .overlay {
                            if selection == i {
                                Circle()
                                    .strokeBorder(Color.primary.opacity(0.85), lineWidth: 2)
                                    .padding(-4)
                            }
                        }
                        .padding(4)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(Palette.swatches[i].name)
                .accessibilityLabel(Palette.swatches[i].name)
            }
        }
    }
}

/// Monday-to-Sunday toggle chips.
struct DayChips: View {
    @Binding var selection: Set<Int>

    var body: some View {
        HStack(spacing: 5) {
            ForEach(1...7, id: \.self) { day in
                let on = selection.contains(day)
                Button {
                    if on {
                        if selection.count > 1 { selection.remove(day) }
                    } else {
                        selection.insert(day)
                    }
                } label: {
                    Text(Weekday.shortName(day))
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 38, height: 24)
                        .foregroundStyle(on ? Color.white : Color.primary.opacity(0.75))
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(on ? Color.accentColor : Color.primary.opacity(0.07))
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// A Date binding for a "minutes since midnight" value, for DatePicker.
extension Binding where Value == Int {
    func asTimeOfDay() -> Binding<Date> {
        Binding<Date>(
            get: { Minutes.date(wrappedValue, on: Date()) },
            set: { wrappedValue = Minutes.of($0) }
        )
    }
}
