//
//  PersonReminders.swift
//  Birthday
//
//  Birthday Pro: a different heads-up for specific people ("remind me 2 weeks before Mom's").
//  Stored on the device in the App Group, keyed by BirthdayEntry.id.
//

import Foundation

enum PersonReminders {
    static let key = "person_headsup_v1"
    /// Per-person choices: 0 = no heads-up for this person. (Not set = use the app-wide setting.)
    static let choices = [0, 1, 3, 7, 14, 30]

    static func load(defaults: UserDefaults = AppGroup.defaults) -> [String: Int] {
        defaults.dictionary(forKey: key) as? [String: Int] ?? [:]
    }

    /// `days == nil` goes back to the app-wide heads-up.
    @discardableResult
    static func set(_ days: Int?, for entryID: String, defaults: UserDefaults = AppGroup.defaults) -> [String: Int] {
        var all = load(defaults: defaults)
        all[entryID] = days.map { max($0, 0) }
        defaults.set(all, forKey: key)
        return all
    }

    static func remove(entryID: String, defaults: UserDefaults = AppGroup.defaults) {
        set(nil, for: entryID, defaults: defaults)
    }
}

/// Everything the app keeps about one person, removed together when they're deleted.
enum PersonData {
    static func remove(entryID: String) {
        NotesStore.remove(entryID: entryID)
        PersonReminders.remove(entryID: entryID)
        GiftStore.remove(entryID: entryID)
        HiddenPeople.remove(entryID: entryID)
    }
}
