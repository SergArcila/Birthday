//
//  NotesStore.swift
//  Birthday
//
//  Free-form notes and gift ideas per person ("Loves roses"). Stored on this iPhone only,
//  keyed by BirthdayEntry.id, so they work for both Contacts and in-app entries without
//  touching the Contacts database.
//

import Foundation

enum NotesStore {
    private static let key = "person_notes_v1"

    static func load(defaults: UserDefaults = .standard) -> [String: String] {
        guard let data = defaults.data(forKey: key) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }

    static func save(_ notes: [String: String], defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(notes), forKey: key)
    }

    /// Sets (or, when blank, clears) the note for one person and returns the new dictionary.
    @discardableResult
    static func set(_ text: String, for entryID: String, defaults: UserDefaults = .standard) -> [String: String] {
        var notes = load(defaults: defaults)
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            notes[entryID] = nil
        } else {
            notes[entryID] = text
        }
        save(notes, defaults: defaults)
        return notes
    }

    /// Called when a person is deleted so their notes don't linger.
    static func remove(entryID: String, defaults: UserDefaults = .standard) {
        set("", for: entryID, defaults: defaults)
    }
}
