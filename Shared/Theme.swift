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

    /// Animated-feeling mesh used behind celebratory surfaces.
    static var celebrationMesh: MeshGradient {
        MeshGradient(
            width: 3, height: 3,
            points: [[0, 0], [0.5, 0], [1, 0],
                     [0, 0.5], [0.65, 0.45], [1, 0.5],
                     [0, 1], [0.5, 1], [1, 1]],
            colors: [.pink, .orange, .yellow,
                     .purple, .pink, .orange,
                     .indigo, .purple, .pink]
        )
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
