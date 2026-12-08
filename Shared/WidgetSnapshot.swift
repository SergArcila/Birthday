//
//  WidgetSnapshot.swift
//  Shared by the app and the widget
//
//  A small copy of everyone's birthday (and first line of their notes) that the app writes
//  to the App Group container, so the widget never needs Contacts access of its own.
//

import Foundation

struct WidgetPerson: Codable, Hashable, Sendable, Identifiable {
    var id: String          // BirthdayEntry.id
    var name: String
    var shortName: String
    var initials: String
    var month: Int
    var day: Int
    var year: Int?
    /// First line of the person's notes / gift ideas, if any.
    var note: String?
    /// nil = birthday (and older snapshots).
    var kind: EventKind? = nil

    /// "Ana & Ben 💍" for anniversaries and other dates, the plain name for birthdays.
    var displayName: String {
        guard let kind, kind != .birthday else { return name }
        return "\(name) \(kind.emoji)"
    }
}

struct WidgetSnapshot: Codable, Equatable, Sendable {
    var people: [WidgetPerson]

    static let fileName = "widget-snapshot.json"
    static var fileURL: URL? { AppGroup.containerURL?.appendingPathComponent(fileName) }

    static func load(from url: URL? = fileURL) -> WidgetSnapshot? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    /// Writes only when something changed. Returns true if the file was updated.
    @discardableResult
    func save(to url: URL? = fileURL) -> Bool {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys   // stable bytes, so "unchanged" really compares equal
        guard let url, let data = try? encoder.encode(self) else { return false }
        if let existing = try? Data(contentsOf: url), existing == data { return false }
        return (try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])) != nil
    }

    struct Upcoming: Hashable, Sendable {
        let person: WidgetPerson
        let days: Int
        let date: Date
        let age: Int?
    }

    /// People sorted by how soon their next birthday is (then by name).
    func upcoming(from now: Date, calendar: Calendar = .current, limit: Int = 10) -> [Upcoming] {
        people.compactMap { p -> Upcoming? in
            guard let next = BirthdayMath.nextOccurrence(month: p.month, day: p.day, from: now, calendar: calendar)
            else { return nil }
            return Upcoming(person: p,
                            days: BirthdayMath.daysUntilNext(month: p.month, day: p.day, from: now, calendar: calendar),
                            date: next,
                            age: BirthdayMath.ageTurning(birthYear: p.year, month: p.month, day: p.day,
                                                         from: now, calendar: calendar))
        }
        .sorted { ($0.days, $0.person.name.lowercased()) < ($1.days, $1.person.name.lowercased()) }
        .prefix(limit)
        .map { $0 }
    }
}
