//
//  HiddenPeople.swift
//  Birthday
//
//  People you've hidden: no reminders, and they're left out of Upcoming, the calendar
//  and the widget. Stored on the device in the App Group, keyed by BirthdayEntry.id.
//

import Foundation

enum HiddenPeople {
    static let key = "hidden_v1"

    static func load(defaults: UserDefaults = AppGroup.defaults) -> Set<String> {
        Set(defaults.stringArray(forKey: key) ?? [])
    }

    @discardableResult
    static func set(_ hidden: Bool, for entryID: String, defaults: UserDefaults = AppGroup.defaults) -> Set<String> {
        var all = load(defaults: defaults)
        if hidden { all.insert(entryID) } else { all.remove(entryID) }
        defaults.set(all.sorted(), forKey: key)
        return all
    }

    static func remove(entryID: String, defaults: UserDefaults = AppGroup.defaults) {
        set(false, for: entryID, defaults: defaults)
    }
}
