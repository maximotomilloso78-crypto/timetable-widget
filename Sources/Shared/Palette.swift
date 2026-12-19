import SwiftUI

/// A small set of calm, distinguishable colors for subjects.
enum Palette {
    struct Swatch {
        let name: String
        let color: Color
    }

    static let swatches: [Swatch] = [
        Swatch(name: "Blue", color: rgb(0x4C8DF6)),
        Swatch(name: "Indigo", color: rgb(0x7B6CF6)),
        Swatch(name: "Pink", color: rgb(0xE8618C)),
        Swatch(name: "Red", color: rgb(0xEB5A4F)),
        Swatch(name: "Orange", color: rgb(0xF0913A)),
        Swatch(name: "Yellow", color: rgb(0xE2B33C)),
        Swatch(name: "Green", color: rgb(0x46B37B)),
        Swatch(name: "Teal", color: rgb(0x33AFC0)),
        Swatch(name: "Graphite", color: rgb(0x8C929C)),
    ]

    static func color(_ index: Int) -> Color {
        swatches[((index % swatches.count) + swatches.count) % swatches.count].color
    }

    private static func rgb(_ hex: UInt32) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension Subject {
    var tint: Color { Palette.color(color) }
}

extension ClassOccurrence {
    var tint: Color { subject.tint }
}
