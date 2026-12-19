import AppKit
import SwiftUI

/// Renders the widgets and the week grid to PNGs (used for the README and
/// for checking the design without adding widgets to the desktop).
@main
struct RenderPreviews {
    // Widget sizes on macOS, in points.
    static let small = CGSize(width: 170, height: 170)
    static let medium = CGSize(width: 364, height: 170)
    static let large = CGSize(width: 364, height: 382)

    @MainActor
    static func main() {
        let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "docs", isDirectory: true)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

        let timetable = Timetable.sample
        let inClass = date(weekday: 2, hour: 11, minute: 22)   // Tuesday, during Mathematics
        let between = date(weekday: 2, hour: 12, minute: 41)   // Tuesday, before History

        for scheme in [ColorScheme.light, .dark] {
            let name = scheme == .dark ? "dark" : "light"
            let showcase = Showcase(timetable: timetable, inClass: inClass, between: between, scheme: scheme)
            render(showcase, size: showcase.size, scheme: scheme, to: out.appendingPathComponent("widgets-\(name).png"))

            let app = AppShot(timetable: timetable, now: inClass, scheme: scheme)
            render(app, size: AppShot.size, scheme: scheme, to: out.appendingPathComponent("app-\(name).png"))
        }
    }

    /// A date in the current week (ISO weekday) at a given time.
    static func date(weekday: Int, hour: Int, minute: Int) -> Date {
        let cal = Calendar.current
        let today = Date()
        let day = cal.date(byAdding: .day, value: weekday - Weekday.iso(of: today), to: cal.startOfDay(for: today))!
        return cal.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
    }

    @MainActor
    static func render<V: View>(_ view: V, size: CGSize, scheme: ColorScheme, to url: URL) {
        let content = view
            .frame(width: size.width, height: size.height)
            .environment(\.colorScheme, scheme)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        var image: CGImage?
        NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)!.performAsCurrentDrawingAppearance {
            image = renderer.cgImage
        }
        guard let image,
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            print("✗ could not render \(url.lastPathComponent)")
            return
        }
        do {
            try png.write(to: url)
            print("✓ \(url.path)")
        } catch {
            print("✗ \(url.lastPathComponent): \(error)")
        }
    }
}

// MARK: - Widget showcase

private struct Wallpaper: View {
    let scheme: ColorScheme

    var body: some View {
        if scheme == .dark {
            LinearGradient(colors: [Color(red: 0.10, green: 0.11, blue: 0.16), Color(red: 0.17, green: 0.14, blue: 0.22)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        } else {
            LinearGradient(colors: [Color(red: 0.86, green: 0.89, blue: 0.95), Color(red: 0.95, green: 0.90, blue: 0.88)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

private struct WidgetCard<Content: View>: View {
    let size: CGSize
    let scheme: ColorScheme
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(scheme == .dark ? Color(white: 0.12) : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.primary.opacity(scheme == .dark ? 0.08 : 0.04))
            )
            .shadow(color: .black.opacity(scheme == .dark ? 0.35 : 0.10), radius: 14, y: 6)
    }
}

private struct Showcase: View {
    let timetable: Timetable
    let inClass: Date
    let between: Date
    let scheme: ColorScheme

    let gap: CGFloat = 22
    let pad: CGFloat = 44

    var size: CGSize {
        CGSize(width: RenderPreviews.large.width * 3 + gap * 2 + pad * 2,
               height: RenderPreviews.large.height + pad * 2)
    }

    var body: some View {
        let s = RenderPreviews.self
        ZStack {
            Wallpaper(scheme: scheme)
            HStack(alignment: .top, spacing: gap) {
                VStack(alignment: .leading, spacing: gap) {
                    HStack(spacing: gap) {
                        WidgetCard(size: s.small, scheme: scheme) {
                            UpNextSmallView(agenda: DayAgenda(timetable: timetable, now: inClass))
                        }
                        WidgetCard(size: s.small, scheme: scheme) {
                            UpNextSmallView(agenda: DayAgenda(timetable: timetable, now: between))
                        }
                    }
                    WidgetCard(size: s.medium, scheme: scheme) {
                        UpNextMediumView(agenda: DayAgenda(timetable: timetable, now: inClass))
                    }
                }
                .frame(width: s.large.width, alignment: .leading)
                WidgetCard(size: s.large, scheme: scheme) {
                    TodayView(agenda: DayAgenda(timetable: timetable, now: inClass))
                }
                WidgetCard(size: s.large, scheme: scheme) {
                    WeekWidgetView(timetable: timetable, now: inClass)
                }
            }
        }
    }
}

// MARK: - App window

private struct AppShot: View {
    static let size = CGSize(width: 1100, height: 700)
    let timetable: Timetable
    let now: Date
    let scheme: ColorScheme

    var body: some View {
        ZStack {
            Wallpaper(scheme: scheme)
            VStack(spacing: 0) {
                // A plain title bar so the image reads as a window.
                ZStack {
                    HStack(spacing: 8) {
                        ForEach([Color(red: 1, green: 0.37, blue: 0.34), Color(red: 1, green: 0.74, blue: 0.18), Color(red: 0.16, green: 0.79, blue: 0.25)], id: \.self) {
                            Circle().fill($0).frame(width: 12, height: 12)
                        }
                        Spacer()
                    }
                    Text("Timetable").font(.system(size: 13, weight: .semibold))
                }
                .padding(.horizontal, 16)
                .frame(height: 44)
                Divider().opacity(0.6)
                WeekGrid(timetable: timetable, now: now, scrollable: false, minHourHeight: 40)
            }
            .background(scheme == .dark ? Color(white: 0.12) : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
            .shadow(color: .black.opacity(scheme == .dark ? 0.4 : 0.14), radius: 24, y: 10)
            .padding(40)
        }
    }
}
