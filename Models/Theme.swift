import SwiftUI

let themeModeDefaultsKey = "CodexSwitcherThemeMode"

enum AppThemeMode: String, CaseIterable, Identifiable {
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var systemImage: String {
        switch self {
        case .light: return "sun.max.fill"
        case .dark: return "moon.stars.fill"
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .light: return .light
        case .dark: return .dark
        }
    }

    var accent: Color {
        switch self {
        case .light: return Color(red: 0.06, green: 0.43, blue: 0.92)
        case .dark: return Color(red: 0.45, green: 0.72, blue: 1.0)
        }
    }
}
