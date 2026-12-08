//
//  BirthdayMath.swift
//  Shared by the app and the widget
//
//  Pure date math for birthdays. Everything takes an explicit `now` and `Calendar`
//  so it is deterministic and unit-testable.
//

import Foundation

enum BirthdayMath {
    /// Contacts uses year 1604 as a "no year" placeholder on some accounts; treat implausible years as unknown.
    static func sanitizedYear(_ year: Int?) -> Int? {
        guard let year, year > 1604, year < 3000 else { return nil }
        return year
    }

    /// The calendar day a birthday (month/day) is celebrated in `year`, as start of day.
    /// Days that don't exist in that year are clamped to the month's last day,
    /// so Feb 29 is celebrated on Feb 28 in non-leap years.
    static func occurrence(month: Int, day: Int, inYear year: Int, calendar: Calendar) -> Date? {
        guard (1...12).contains(month), day >= 1,
              let firstOfMonth = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let daysInMonth = calendar.range(of: .day, in: .month, for: firstOfMonth)?.count
        else { return nil }
        let clampedDay = min(day, daysInMonth)
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: clampedDay))
        else { return nil }
        return calendar.startOfDay(for: date)
    }

    /// Next celebration on or after the day containing `now` (today counts), as start of day.
    static func nextOccurrence(month: Int, day: Int, from now: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: now)
        let year = calendar.component(.year, from: today)
        for y in year...(year + 1) {
            if let d = occurrence(month: month, day: day, inYear: y, calendar: calendar), d >= today {
                return d
            }
        }
        return nil
    }

    /// Whole calendar days from today to the next celebration (0 = today).
    static func daysUntilNext(month: Int, day: Int, from now: Date, calendar: Calendar) -> Int {
        guard let next = nextOccurrence(month: month, day: day, from: now, calendar: calendar) else { return 0 }
        let today = calendar.startOfDay(for: now)
        return max(calendar.dateComponents([.day], from: today, to: next).day ?? 0, 0)
    }

    /// How many days ago this year's celebration was, if it already passed this calendar year
    /// (today doesn't count as passed). `nil` when it's today or still to come.
    static func daysSincePassedThisYear(month: Int, day: Int, from now: Date, calendar: Calendar) -> Int? {
        let today = calendar.startOfDay(for: now)
        let year = calendar.component(.year, from: today)
        guard let occ = occurrence(month: month, day: day, inYear: year, calendar: calendar), occ < today
        else { return nil }
        return calendar.dateComponents([.day], from: occ, to: today).day
    }

    /// The age someone turns on their next birthday, if the birth year is known.
    static func ageTurning(birthYear: Int?, month: Int, day: Int, from now: Date, calendar: Calendar) -> Int? {
        guard let birthYear = sanitizedYear(birthYear),
              let next = nextOccurrence(month: month, day: day, from: now, calendar: calendar)
        else { return nil }
        let age = calendar.component(.year, from: next) - birthYear
        return age > 0 ? age : nil
    }

    /// Whether the birthday (month/day) is celebrated on the calendar day containing `date`.
    static func isCelebrated(month: Int, day: Int, on date: Date, calendar: Calendar) -> Bool {
        let year = calendar.component(.year, from: date)
        guard let occ = occurrence(month: month, day: day, inYear: year, calendar: calendar) else { return false }
        return calendar.isDate(occ, inSameDayAs: date)
    }
}
