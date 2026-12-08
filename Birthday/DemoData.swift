//
//  DemoData.swift
//  Birthday
//
//  Sample people for App Store screenshots. Debug builds only: launch with `-DemoData YES`.
//  Nothing here ships in a Release build, and demo mode never reads Contacts or schedules reminders.
//

import Foundation

enum DemoData {
    static var isEnabled: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "DemoData")
        #else
        false
        #endif
    }

    #if DEBUG
    /// (first, last, days from today, birth year, phone, note)
    private static let people: [(String, String, Int, Int?, String?, String?)] = [
        ("Mom", "", 0, 1966, "555-0100", "Loves roses 🌹 and dark chocolate"),
        ("Sofia", "Martinez", 3, 1994, "555-0101", "Pottery class gift card"),
        ("James", "Carter", 9, 1990, "555-0102", "Coffee beans, light roast ☕️"),
        ("Grandpa", "Joe", 16, 1948, nil, "Crossword book + warm socks"),
        ("Emma", "Wilson", 24, 2001, "555-0104", "Size M · loves hiking"),
        ("Lucas", "Brown", 41, 2016, nil, "LEGO space set 🚀"),
        ("Olivia", "Chen", 58, 1988, "555-0106", nil),
        ("Noah", "Patel", 77, 1979, "555-0107", nil),
        ("Ava", "Johnson", 103, 1999, "555-0108", "Vinyl records"),
        ("Daniel", "Kim", 131, nil, "555-0109", nil),
        ("Mia", "Rossi", 166, 1992, nil, nil),
        ("Ethan", "Nguyen", 204, 1985, "555-0111", nil),
    ]

    private static func id(_ index: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index + 1))!
    }

    static func entries(now: Date, calendar: Calendar = .current) -> [BirthdayEntry] {
        birthdays(now: now, calendar: calendar) + [anniversary(now: now, calendar: calendar)]
    }

    /// Mom & Dad's anniversary, 33 days out (a Pro feature in the screenshots).
    private static func anniversary(now: Date, calendar: Calendar) -> BirthdayEntry {
        let date = calendar.date(byAdding: .day, value: 33, to: now) ?? now
        let c = calendar.dateComponents([.month, .day], from: date)
        return BirthdayEntry(source: .manual(id: id(99)), firstName: "Mom & Dad", lastName: "",
                             month: c.month ?? 1, day: c.day ?? 1, year: 1991, kind: .anniversary)
    }

    /// Mom's gift list.
    static func gifts(now: Date, calendar: Calendar = .current) -> [String: [GiftItem]] {
        let year = calendar.component(.year, from: now)
        return [featuredID: [
            GiftItem(title: "Dozen red roses", status: .bought, year: year, price: 45),
            GiftItem(title: "Dark chocolate tasting box"),
            GiftItem(title: "Gardening hat"),
            GiftItem(title: "Cashmere scarf", status: .given, year: year - 1, price: 80),
        ]]
    }

    private static func birthdays(now: Date, calendar: Calendar) -> [BirthdayEntry] {
        people.enumerated().map { i, p in
            let date = calendar.date(byAdding: .day, value: p.2, to: now) ?? now
            let c = calendar.dateComponents([.month, .day, .year], from: date)
            // Keep the age right when the next birthday falls in next year.
            let year = p.3.map { $0 + ((c.year ?? 0) - calendar.component(.year, from: now)) }
            return BirthdayEntry(source: .manual(id: id(i)), firstName: p.0, lastName: p.1,
                                 month: c.month ?? 1, day: c.day ?? 1, year: year,
                                 phoneNumbers: p.4.map { [$0] } ?? [])
        }
    }

    /// The person shown on the detail-page screenshot (Mom, birthday today, with a note).
    static var featuredID: String { BirthdayEntry.Source.manual(id: id(0)).entryID }

    static var notes: [String: String] {
        var result: [String: String] = [:]
        for (i, p) in people.enumerated() {
            if let note = p.5 { result[BirthdayEntry.Source.manual(id: id(i)).entryID] = note }
        }
        return result
    }

    static let missing: [MissingBirthdayContact] = [
        ("Alex", "Rivera"), ("Chloe", "Davis"), ("Ben", "Thompson"), ("Hannah", "Lee"),
        ("Jordan", "Smith"), ("Priya", "Shah"), ("Sam", "Taylor"),
    ].enumerated().map { i, n in
        MissingBirthdayContact(id: "demo-missing-\(i)", firstName: n.0, lastName: n.1, imageData: nil)
    }
    #endif
}
