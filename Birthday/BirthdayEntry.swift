//
//  BirthdayEntry.swift
//  Birthday
//
//  One unified birthday record, whether it came from Contacts or was entered manually.
//

import Foundation

struct BirthdayEntry: Identifiable, Hashable, Sendable {
    enum Source: Hashable, Sendable {
        case contact(id: String)   // CNContact.identifier
        case manual(id: UUID)      // ManualBirthday.id

        var entryID: String {
            switch self {
            case .contact(let id): "contact:\(id)"
            case .manual(let id):  "manual:\(id.uuidString)"
            }
        }
    }

    let source: Source
    var firstName: String
    var lastName: String
    var month: Int
    var day: Int
    /// Birth year if known (and plausible). `nil` when the year is unknown.
    var year: Int?
    var phoneNumbers: [String] = []
    /// Contact thumbnail photo, if any.
    var imageData: Data?
    /// Birthday, anniversary or another yearly date (the last two are in-app entries, Pro).
    var kind: EventKind = .birthday
    /// What an `.other` date is, e.g. "Adoption day".
    var label: String?

    init(source: Source,
         firstName: String,
         lastName: String,
         month: Int,
         day: Int,
         year: Int?,
         phoneNumbers: [String] = [],
         imageData: Data? = nil,
         kind: EventKind = .birthday,
         label: String? = nil) {
        self.source = source
        self.firstName = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        self.lastName = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
        self.month = month
        self.day = day
        self.year = BirthdayMath.sanitizedYear(year)
        self.phoneNumbers = phoneNumbers
        self.imageData = imageData
        self.kind = kind
        let trimmed = label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.label = trimmed.isEmpty ? nil : trimmed
    }

    /// Stable across reloads, so SwiftUI keeps row identity (and notes stay attached).
    var id: String { source.entryID }

    var contactId: String? {
        if case .contact(let id) = source { return id }
        return nil
    }

    var manualId: UUID? {
        if case .manual(let id) = source { return id }
        return nil
    }

    var isManual: Bool { manualId != nil }

    var initials: String {
        let letters = [firstName, lastName].compactMap(\.first).map(String.init)
        return letters.isEmpty ? "🎂" : letters.joined().uppercased()
    }

    var fullName: String {
        let name = [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
        return name.isEmpty ? String(localized: "Unnamed") : name
    }

    /// First name when available; used in notifications ("Today: Ana, Carlos").
    var shortName: String { firstName.isEmpty ? fullName : firstName }

    /// "Birthday", "Anniversary", or the label of another yearly date ("Adoption day").
    var occasion: String {
        switch kind {
        case .birthday: String(localized: "Birthday")
        case .anniversary: String(localized: "Anniversary")
        case .other: label ?? String(localized: "Special day")
        }
    }

    /// Name as used in reminders and the hero card: "Mom", or "Ana & Ben 💍" for other dates.
    var celebrationName: String {
        kind == .birthday ? shortName : "\(fullName) \(kind.emoji)"
    }

    /// Two entries with the same normalized name and month/day are treated as the same person.
    var dedupeKey: String {
        let folded = fullName
            .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        // An anniversary on someone's birthday is a different event, not a duplicate.
        let suffix = kind == .birthday ? "" : "|\(kind.rawValue)|\(label ?? "")"
        return "\(folded)|\(month)|\(day)\(suffix)"
    }
}

extension BirthdayEntry {
    /// Combine contacts and manual entries, removing duplicates.
    /// Contacts win over manual entries (they carry phone numbers and are editable in Contacts);
    /// a missing year or phone number on the kept entry is filled in from the duplicate.
    static func merge(contacts: [BirthdayEntry], manual: [BirthdayEntry]) -> [BirthdayEntry] {
        var result: [BirthdayEntry] = []
        var indexByKey: [String: Int] = [:]
        for entry in contacts + manual {
            let key = entry.dedupeKey
            if let i = indexByKey[key] {
                if result[i].year == nil { result[i].year = entry.year }
                if result[i].phoneNumbers.isEmpty { result[i].phoneNumbers = entry.phoneNumbers }
                if result[i].imageData == nil { result[i].imageData = entry.imageData }
            } else {
                indexByKey[key] = result.count
                result.append(entry)
            }
        }
        return result
    }
}

// MARK: - Date math conveniences

extension BirthdayEntry {
    func nextOccurrence(from now: Date, calendar: Calendar = .current) -> Date? {
        BirthdayMath.nextOccurrence(month: month, day: day, from: now, calendar: calendar)
    }

    func daysUntilNext(from now: Date, calendar: Calendar = .current) -> Int {
        BirthdayMath.daysUntilNext(month: month, day: day, from: now, calendar: calendar)
    }

    /// Days since this year's celebration, if it already passed this year.
    func daysSincePassed(from now: Date, calendar: Calendar = .current) -> Int? {
        BirthdayMath.daysSincePassedThisYear(month: month, day: day, from: now, calendar: calendar)
    }

    /// This year's celebration day (start of day).
    func occurrenceThisYear(from now: Date, calendar: Calendar = .current) -> Date? {
        BirthdayMath.occurrence(month: month, day: day, inYear: calendar.component(.year, from: now), calendar: calendar)
    }

    /// The age they turned (or turn) this calendar year, if the birth year is known.
    func ageThisYear(from now: Date, calendar: Calendar = .current) -> Int? {
        guard let year else { return nil }
        let age = calendar.component(.year, from: now) - year
        return age > 0 ? age : nil
    }

    func ageTurning(from now: Date, calendar: Calendar = .current) -> Int? {
        BirthdayMath.ageTurning(birthYear: year, month: month, day: day, from: now, calendar: calendar)
    }
}
