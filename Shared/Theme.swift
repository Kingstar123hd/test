import SwiftUI
import UIKit

extension Color {
    static let track = adaptive(light: 0xEBE6FB, dark: 0x2A2148)
    static let fresh = adaptive(light: 0xDDD4FF, dark: 0x3A2D6B)
    static let soon = adaptive(light: 0xB8A6FF, dark: 0x5B46AD)
    static let late = adaptive(light: 0xFF6A4D, dark: 0xFF6A4D)
    static let ground = adaptive(light: 0xFFFFFF, dark: 0x150F26)
    static let ink = adaptive(light: 0x1B1233, dark: 0xF4F0FF)
    static let softInk = adaptive(light: 0x5B5278, dark: 0xB9AEE0)
    static let onLate = adaptive(light: 0x1B1233, dark: 0x1B1233)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1)
        })
    }
}

struct Suggestion: Identifiable, Hashable {
    let name: String
    let everyDays: Int
    var id: String { name }

    static let all: [Suggestion] = [
        Suggestion(name: "Change the air filter", everyDays: 90),
        Suggestion(name: "Wash the sheets", everyDays: 14),
        Suggestion(name: "Replace my toothbrush", everyDays: 90),
        Suggestion(name: "Test the smoke alarms", everyDays: 30),
        Suggestion(name: "Get an oil change", everyDays: 180),
        Suggestion(name: "Back up my computer", everyDays: 30),
        Suggestion(name: "Descale the coffee maker", everyDays: 90),
        Suggestion(name: "See the dentist", everyDays: 180)
    ]
}

/// A number of days with a readable label.
struct RepeatChoice: Identifiable {
    let days: Int
    let label: String
    var id: Int { days }

    static let presets: [RepeatChoice] = [
        RepeatChoice(days: 7, label: "Every week"),
        RepeatChoice(days: 14, label: "Every 2 weeks"),
        RepeatChoice(days: 30, label: "Every month"),
        RepeatChoice(days: 90, label: "Every 3 months"),
        RepeatChoice(days: 180, label: "Every 6 months"),
        RepeatChoice(days: 365, label: "Every year"),
        RepeatChoice(days: 0, label: "No schedule")
    ]

    static func label(for days: Int) -> String {
        presets.first { $0.days == days }?.label ?? "Every \(DueStatus.count(days))"
    }
}
