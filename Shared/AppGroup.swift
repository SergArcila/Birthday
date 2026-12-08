//
//  AppGroup.swift
//  Shared by the app and the widget
//
//  The App Group container lets the widget read what the app saved. Everything stays on
//  this iPhone; the group is just a folder both get to see.
//

import Foundation

enum AppGroup {
    static let identifier = "group.SergioArcila.Birthday"

    /// Shared UserDefaults. Falls back to the app's own defaults if the group is unavailable.
    static let defaults: UserDefaults = UserDefaults(suiteName: identifier) ?? .standard

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }

    /// Keys that used to live in the app's own UserDefaults (before the widget existed).
    static let legacyKeys = ["manual_birthdays_v1", "person_notes_v1"]

    /// Copies in-app birthdays and notes into the shared container once. The old copies are
    /// left in place as a safety net.
    static func migrateLegacyDefaults(from old: UserDefaults = .standard, to new: UserDefaults = defaults) {
        guard old !== new else { return }
        for key in legacyKeys where new.object(forKey: key) == nil {
            if let value = old.object(forKey: key) { new.set(value, forKey: key) }
        }
    }
}
