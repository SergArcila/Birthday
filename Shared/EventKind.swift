//
//  EventKind.swift
//  Shared by the app and the widget
//
//  What a yearly date celebrates. Birthdays are free; anniversaries and other yearly
//  dates are a Birthday Pro feature (and only for "In App Only" entries).
//

import Foundation

enum EventKind: String, Codable, CaseIterable, Sendable {
    case birthday, anniversary, other

    var symbol: String {
        switch self {
        case .birthday: "birthday.cake"
        case .anniversary: "heart.fill"
        case .other: "star.fill"
        }
    }

    var emoji: String {
        switch self {
        case .birthday: "🎂"
        case .anniversary: "💍"
        case .other: "⭐️"
        }
    }

    var name: LocalizedStringResource {
        switch self {
        case .birthday: "Birthday"
        case .anniversary: "Anniversary"
        case .other: "Other"
        }
    }

    /// "Turns 60" for a birthday, "25 years" for anything else.
    func yearsText(_ years: Int, today: Bool = false) -> String {
        switch (self, today) {
        case (.birthday, false): String(localized: "Turns \(years)")
        case (.birthday, true): String(localized: "Turns \(years) today")
        case (_, false): String(localized: "\(years) years")
        case (_, true): String(localized: "\(years) years today")
        }
    }
}
