//
//  NotificationScheduler.swift
//  Birthday
//
//  Plans and schedules local birthday reminders.
//
//  iOS keeps at most 64 pending local notifications per app, so we schedule a rolling
//  window of the next `limit` reminders and rebuild it whenever the app opens, goes to the
//  background, data changes, settings change, or a background refresh runs.
//
//  Triggers use floating date components (year/month/day/hour/minute, no time zone), so a
//  9:00 reminder fires at 9:00 local time even after DST or time-zone changes.
//

import Foundation
import UserNotifications

// MARK: - Settings

struct NotificationSettings: Equatable, Sendable {
    static let enabledKey = "notifications.enabled"
    static let minutesKey = "notifications.minutesAfterMidnight"
    static let headsUpKey = "notifications.headsUpDays"

    static let defaultMinutes = 9 * 60      // 9:00 AM
    static let defaultHeadsUpDays = 3
    static let headsUpChoices = [0, 1, 3, 7, 14]

    var enabled: Bool = true
    /// Reminder time as minutes after midnight (local time).
    var minutesAfterMidnight: Int = defaultMinutes
    /// Days before the birthday for the heads-up reminder; 0 = off.
    var headsUpDays: Int = defaultHeadsUpDays

    var hour: Int { minutesAfterMidnight / 60 }
    var minute: Int { minutesAfterMidnight % 60 }

    static func load(from defaults: UserDefaults = .standard) -> NotificationSettings {
        var s = NotificationSettings()
        if defaults.object(forKey: enabledKey) != nil { s.enabled = defaults.bool(forKey: enabledKey) }
        if defaults.object(forKey: minutesKey) != nil {
            s.minutesAfterMidnight = min(max(defaults.integer(forKey: minutesKey), 0), 24 * 60 - 1)
        }
        if defaults.object(forKey: headsUpKey) != nil { s.headsUpDays = max(defaults.integer(forKey: headsUpKey), 0) }
        return s
    }

    /// "Off", "1 day before", "1 week before", "1 month before"…
    static func headsUpLabel(_ days: Int) -> String {
        switch days {
        case 0: String(localized: "Off")
        case 1: String(localized: "1 day before")
        case 7: String(localized: "1 week before")
        case 14: String(localized: "2 weeks before")
        case 30: String(localized: "1 month before")
        default: String(localized: "\(days) days before")
        }
    }
}

// MARK: - Plan (pure, unit-tested)

struct PlannedNotification: Equatable, Sendable {
    enum Kind: String, Sendable { case today, headsUp }

    let kind: Kind
    let identifier: String
    /// Floating local components: year, month, day, hour, minute.
    let fireComponents: DateComponents
    let title: String
    let body: String
    /// Entries whose birthday this reminder is about.
    let entryIDs: [String]
    /// Phone number for the "Message" action (only when exactly one person, with a number).
    var messageNumber: String? = nil
    /// Text to fill in when "Message" is tapped (Birthday Pro message template).
    var messageBody: String? = nil
}

enum NotificationScheduler {
    static let identifierPrefix = "birthday."
    static let testIdentifier = "birthday.test"
    /// Leave a few of the 64 slots free (e.g. for the test notification).
    static let defaultLimit = 60

    /// Build the next `limit` reminders after `now`: at most one "today" reminder per day, and one
    /// "heads-up" reminder per day and lead time, each grouping every birthday that falls on that day.
    /// `headsUpOverrides` (Birthday Pro) gives some people their own lead time (0 = none).
    static func plan(entries: [BirthdayEntry],
                     notes: [String: String] = [:],
                     headsUpOverrides: [String: Int] = [:],
                     messageTemplate: String? = nil,
                     settings: NotificationSettings,
                     now: Date,
                     calendar: Calendar,
                     limit: Int = defaultLimit,
                     horizonDays: Int = 400) -> [PlannedNotification] {
        guard settings.enabled, !entries.isEmpty, limit > 0 else { return [] }

        let today = calendar.startOfDay(for: now)
        let headsUp = max(settings.headsUpDays, 0)
        let leadTimes = Set([headsUp] + headsUpOverrides.values).filter { $0 > 0 }.sorted()
        var result: [PlannedNotification] = []

        for offset in 0..<horizonDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let fire = calendar.date(bySettingHour: settings.hour, minute: settings.minute, second: 0, of: day)
            else { continue }
            if fire <= now { continue }   // today's time has already passed

            let comps = DateComponents(year: calendar.component(.year, from: day),
                                       month: calendar.component(.month, from: day),
                                       day: calendar.component(.day, from: day),
                                       hour: settings.hour,
                                       minute: settings.minute)
            let stamp = String(format: "%04d-%02d-%02d", comps.year!, comps.month!, comps.day!)

            let todays = celebrating(on: day, in: entries, calendar: calendar)
            if !todays.isEmpty {
                result.append(PlannedNotification(
                    kind: .today,
                    identifier: "\(identifierPrefix)today.\(stamp)",
                    fireComponents: comps,
                    title: todayTitle(for: todays),
                    body: todayBody(for: todays, on: day, calendar: calendar),
                    entryIDs: todays.map(\.id),
                    messageNumber: todays.count == 1 ? todays[0].phoneNumbers.first : nil,
                    messageBody: todays.count == 1
                        ? messageTemplate.flatMap {
                            MessageTemplates.render($0, name: todays[0].shortName,
                                                    age: todays[0].ageTurning(from: day, calendar: calendar))
                        }
                        : nil))
                if result.count >= limit { break }
            }

            for lead in leadTimes {
                guard let target = calendar.date(byAdding: .day, value: lead, to: day) else { continue }
                let upcoming = celebrating(on: target, in: entries, calendar: calendar)
                    .filter { (headsUpOverrides[$0.id] ?? headsUp) == lead }
                guard !upcoming.isEmpty else { continue }
                result.append(PlannedNotification(
                    kind: .headsUp,
                    identifier: lead == headsUp
                        ? "\(identifierPrefix)headsup.\(stamp)"
                        : "\(identifierPrefix)headsup.\(stamp).\(lead)d",
                    fireComponents: comps,
                    title: headsUpTitle(for: upcoming, daysAhead: lead),
                    body: headsUpBody(for: upcoming, notes: notes),
                    entryIDs: upcoming.map(\.id)))
                if result.count >= limit { break }
            }
            if result.count >= limit { break }
        }
        return result
    }

    /// Entries celebrated on the given day, sorted by name.
    static func celebrating(on day: Date, in entries: [BirthdayEntry], calendar: Calendar) -> [BirthdayEntry] {
        entries
            .filter { BirthdayMath.isCelebrated(month: $0.month, day: $0.day, on: day, calendar: calendar) }
            .sorted { $0.fullName.localizedStandardCompare($1.fullName) == .orderedAscending }
    }

    /// Short names, falling back to full names when two people share a first name.
    /// Anniversaries and other dates use the full name and their emoji ("Ana & Ben 💍").
    static func displayNames(_ entries: [BirthdayEntry], max: Int = 4) -> String {
        let birthdays = entries.filter { $0.kind == .birthday }
        let firstNameCounts = Dictionary(grouping: birthdays, by: { $0.shortName.lowercased() }).mapValues(\.count)
        let names = entries.map { e in
            e.kind != .birthday ? e.celebrationName
                : firstNameCounts[e.shortName.lowercased(), default: 0] > 1 ? e.fullName : e.shortName
        }
        if names.count <= max { return names.joined(separator: ", ") }
        let shown = names.prefix(max - 1).joined(separator: ", ")
        return String(localized: "\(shown) + \(names.count - (max - 1)) more")
    }

    static func todayTitle(for entries: [BirthdayEntry]) -> String {
        entries.allSatisfy { $0.kind == .birthday }
            ? String(localized: "🎂 Today: \(displayNames(entries))")
            : String(localized: "🎉 Today: \(displayNames(entries))")
    }

    static func todayBody(for entries: [BirthdayEntry], on day: Date, calendar: Calendar) -> String {
        let ages = entries.compactMap { e -> String? in
            guard let age = BirthdayMath.ageTurning(birthYear: e.year, month: e.month, day: e.day,
                                                    from: day, calendar: calendar) else { return nil }
            switch e.kind {
            case .birthday: return String(localized: "\(e.shortName) turns \(age)")
            case .anniversary: return String(localized: "\(e.fullName): \(age) years together")
            case .other: return String(localized: "\(e.occasion): \(age) years")
            }
        }
        if ages.isEmpty { return String(localized: "Don’t forget to send a message!") }
        return ages.joined(separator: " · ")
    }

    /// "🎁 Loves roses" for one person, "🎁 Mom: roses · Ana: books" for several,
    /// or a generic nudge when nobody has notes.
    static func headsUpBody(for entries: [BirthdayEntry], notes: [String: String], maxLength: Int = 120) -> String {
        let withNotes = entries.compactMap { e -> (BirthdayEntry, String)? in
            NotesStore.firstLine(notes[e.id]).map { (e, $0) }
        }
        guard !withNotes.isEmpty else { return String(localized: "Plan a message or a gift.") }
        let text = entries.count == 1
            ? withNotes[0].1
            : withNotes.prefix(3).map { "\($0.0.shortName): \($0.1)" }.joined(separator: " · ")
        let clipped = text.count > maxLength ? String(text.prefix(maxLength - 1)) + "…" : text
        return "🎁 " + clipped
    }

    static func headsUpTitle(for entries: [BirthdayEntry], daysAhead: Int) -> String {
        let names = displayNames(entries)
        let whose: String
        if entries.allSatisfy({ $0.kind == .birthday }) {
            whose = entries.count == 1
                ? String(localized: "\(names)’s birthday")
                : String(localized: "\(names)’s birthdays")
        } else if entries.count == 1, entries[0].kind == .anniversary {
            whose = String(localized: "\(entries[0].fullName)’s anniversary 💍")
        } else if entries.count == 1 {
            whose = "\(entries[0].fullName): \(entries[0].occasion) ⭐️"
        } else {
            whose = names
        }
        if daysAhead == 1 { return String(localized: "Tomorrow: \(whose)") }
        return String(localized: "In \(daysAhead) days: \(whose)")
    }
}

// MARK: - Applying the plan to UNUserNotificationCenter

extension NotificationScheduler {
    enum Authorization { case notDetermined, denied, authorized }

    static func authorization() async -> Authorization {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        default: return .authorized   // authorized, provisional, ephemeral
        }
    }

    /// Shows the system prompt only if the user hasn't answered it yet.
    @discardableResult
    static func requestAuthorizationIfNeeded() async -> Bool {
        switch await authorization() {
        case .authorized: return true
        case .denied: return false
        case .notDetermined:
            return (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
    }

    /// Replace all pending birthday reminders with a fresh rolling window.
    /// Returns the number of reminders scheduled.
    @discardableResult
    static func reschedule(entries: [BirthdayEntry],
                           notes: [String: String] = [:],
                           headsUpOverrides: [String: Int] = [:],
                           messageTemplate: String? = nil,
                           settings: NotificationSettings = .load(),
                           now: Date = Date(),
                           calendar: Calendar = .current) async -> Int {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) && $0 != testIdentifier }
        center.removePendingNotificationRequests(withIdentifiers: ours)

        guard settings.enabled, await authorization() == .authorized else { return 0 }

        let planned = plan(entries: entries, notes: notes, headsUpOverrides: headsUpOverrides,
                           messageTemplate: messageTemplate,
                           settings: settings, now: now, calendar: calendar)
        var scheduled = 0
        for item in planned {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            content.threadIdentifier = "birthdays"
            // Tapping opens the person (or the list when several); "Message" texts them.
            var info: [String: Any] = [NotificationKeys.entryIDs: item.entryIDs]
            if let number = item.messageNumber {
                info[NotificationKeys.messageNumber] = number
                if let body = item.messageBody { info[NotificationKeys.messageBody] = body }
                content.categoryIdentifier = NotificationKeys.messageCategory
            }
            content.userInfo = info
            let trigger = UNCalendarNotificationTrigger(dateMatching: item.fireComponents, repeats: false)
            do {
                try await center.add(UNNotificationRequest(identifier: item.identifier, content: content, trigger: trigger))
                scheduled += 1
            } catch {
                // Skip a single failed request; the next reschedule will retry.
            }
        }
        return scheduled
    }

    /// Number of birthday reminders currently pending (excluding the test notification).
    static func pendingCount() async -> Int {
        await UNUserNotificationCenter.current().pendingNotificationRequests()
            .filter { $0.identifier.hasPrefix(identifierPrefix) && $0.identifier != testIdentifier }
            .count
    }

    /// Fires a sample reminder in a few seconds so the user can check sound/banner settings.
    static func sendTest(entries: [BirthdayEntry], now: Date = Date(), calendar: Calendar = .current) async throws {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        // Preview the real morning reminder for the soonest birthday day, everyone included.
        let soonest = entries.min { $0.daysUntilNext(from: now, calendar: calendar) < $1.daysUntilNext(from: now, calendar: calendar) }
        if let soonest, let day = soonest.nextOccurrence(from: now, calendar: calendar) {
            let group = celebrating(on: day, in: entries, calendar: calendar)
            content.title = todayTitle(for: group)
            let body = todayBody(for: group, on: day, calendar: calendar)
            content.body = String(localized: "\(body)\n(Test) Your morning reminder looks like this.")
        } else {
            content.title = String(localized: "🎂 Test reminder")
            content.body = String(localized: "Birthday reminders will look like this.")
        }
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        try await center.add(UNNotificationRequest(identifier: testIdentifier, content: content, trigger: trigger))
    }
}
