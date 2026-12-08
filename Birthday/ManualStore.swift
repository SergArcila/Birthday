//
//  ManualStore.swift
//  Birthday
//
//  Created by Sergio Arcila on 8/19/25.
//

import Foundation

struct ManualBirthday: Identifiable, Codable, Hashable {
    var id: UUID
    var firstName: String
    var lastName: String
    var month: Int
    var day: Int
    var year: Int?
    /// Optional phone number so Message / Call work for people who aren't in Contacts.
    var phone: String?
    /// nil (older saves) means birthday.
    var kind: EventKind?
    /// What an `.other` date is, e.g. "Adoption day".
    var label: String?

    init(id: UUID = UUID(),
         firstName: String,
         lastName: String,
         month: Int,
         day: Int,
         year: Int? = nil,
         phone: String? = nil,
         kind: EventKind = .birthday,
         label: String? = nil) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.month = month
        self.day = day
        self.year = year
        let trimmed = phone?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.phone = trimmed.isEmpty ? nil : trimmed
        self.kind = kind == .birthday ? nil : kind
        let trimmedLabel = label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.label = kind == .other && !trimmedLabel.isEmpty ? trimmedLabel : nil
    }
}

extension ManualBirthday {
    var entry: BirthdayEntry {
        BirthdayEntry(source: .manual(id: id), firstName: firstName, lastName: lastName,
                      month: month, day: day, year: year,
                      phoneNumbers: phone.map { [$0] } ?? [],
                      kind: kind ?? .birthday, label: label)
    }
}

enum ManualStore {
    private static let key = "manual_birthdays_v1"
    /// Posted after any change so the app can refresh the list and reschedule reminders.
    static let didChange = Notification.Name("ManualStore.didChange")

    static func load() -> [ManualBirthday] {
        guard let data = AppGroup.defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([ManualBirthday].self, from: data)) ?? []
    }

    static func save(_ items: [ManualBirthday]) {
        let data = try? JSONEncoder().encode(items)
        AppGroup.defaults.set(data, forKey: key)
        NotificationCenter.default.post(name: didChange, object: nil)
    }

    static func add(_ item: ManualBirthday) {
        var items = load()
        items.append(item)
        save(items)
    }

    static func remove(id: UUID) {
        var items = load()
        if let idx = items.firstIndex(where: { $0.id == id }) {
            items.remove(at: idx)
            PersonData.remove(entryID: BirthdayEntry.Source.manual(id: id).entryID)
            save(items)
        }
    }
    
    static func update(_ item: ManualBirthday) {
        var items = load()
        if let i = items.firstIndex(where: { $0.id == item.id }) {
            items[i] = item
            save(items)
        }
    }
}
