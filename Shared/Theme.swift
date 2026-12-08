//
//  Theme.swift
//  Shared by the app and the widget
//
//  Colors and the colorful initials avatar used everywhere a person appears.
//

import SwiftUI

enum Theme {
    /// A stable color per person, so avatars keep their color between launches.
    static func color(for name: String) -> Color {
        let palette: [Color] = [.pink, .orange, .purple, .indigo, .teal, .mint, .blue, .red, .cyan, .brown]
        var hash: UInt32 = 5381
        for scalar in name.unicodeScalars { hash = (hash &* 33) &+ scalar.value }
        return palette[Int(hash % UInt32(palette.count))]
    }

    /// The mesh behind celebratory surfaces (hero card, widgets), in the chosen theme.
    static var celebrationMesh: MeshGradient { AppTheme.current.mesh }
}

/// Color themes (Birthday Pro). Sunset is the free default.
enum AppTheme: String, CaseIterable, Identifiable, Sendable {
    case sunset, ocean, forest, berry, midnight, citrus

    static let key = "app_theme_v1"

    var id: String { rawValue }

    /// The saved theme, or Sunset when Pro isn't unlocked.
    static var current: AppTheme {
        resolve(AppGroup.defaults.string(forKey: key), isPro: ProStatus.isUnlocked)
    }

    static func resolve(_ raw: String?, isPro: Bool) -> AppTheme {
        guard isPro, let raw, let theme = AppTheme(rawValue: raw) else { return .sunset }
        return theme
    }

    var name: LocalizedStringResource {
        switch self {
        case .sunset: "Sunset"
        case .ocean: "Ocean"
        case .forest: "Forest"
        case .berry: "Berry"
        case .midnight: "Midnight"
        case .citrus: "Citrus"
        }
    }

    /// Accent for buttons, badges and the calendar.
    var accent: Color {
        switch self {
        case .sunset: Color(red: 1, green: 0.22, blue: 0.37)
        case .ocean: .blue
        case .forest: Color(red: 0.12, green: 0.62, blue: 0.38)
        case .berry: .purple
        case .midnight: .indigo
        case .citrus: .orange
        }
    }

    /// 3 × 3 mesh colors, top-left to bottom-right.
    var colors: [Color] {
        switch self {
        case .sunset: [.pink, .orange, .yellow, .purple, .pink, .orange, .indigo, .purple, .pink]
        case .ocean: [.cyan, .teal, .mint, .blue, .cyan, .teal, .indigo, .blue, .cyan]
        case .forest: [.mint, .green, .yellow, .teal, .green, .mint, .teal, .green, .green]
        case .berry: [.pink, .purple, .pink, .purple, .pink, .indigo, .indigo, .purple, .pink]
        case .midnight: [.indigo, .purple, .blue, .black, .indigo, .purple, .black, .indigo, .blue]
        case .citrus: [.yellow, .orange, .yellow, .orange, .yellow, .orange, .red, .orange, .yellow]
        }
    }

    var mesh: MeshGradient {
        MeshGradient(
            width: 3, height: 3,
            points: [[0, 0], [0.5, 0], [1, 0],
                     [0, 0.5], [0.65, 0.45], [1, 0.5],
                     [0, 1], [0.5, 1], [1, 1]],
            colors: colors
        )
    }
}

private struct AppThemeKey: EnvironmentKey {
    static let defaultValue: AppTheme = .sunset
}

extension EnvironmentValues {
    /// The theme in effect (already falls back to Sunset without Pro).
    var appTheme: AppTheme {
        get { self[AppThemeKey.self] }
        set { self[AppThemeKey.self] = newValue }
    }
}

/// Gradient circle with a person's initials; stable color per name.
struct InitialsAvatar: View {
    let name: String
    let initials: String
    var size: CGFloat = 44

    var body: some View {
        let base = Theme.color(for: name)
        ZStack {
            LinearGradient(colors: [base.mix(with: .white, by: 0.25), base],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Text(initials)
                .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.5)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}
