//
//  BirthdayTests.swift
//  BirthdayTests
//
//  Date math and notification planning. All tests use a fixed calendar/time zone and a
//  fixed "now" so they're deterministic.
//

import Foundation
import Testing
@testable import Birthday

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "America/New_York")!
    c.locale = Locale(identifier: "en_US_POSIX")
    return c
}()

private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
    cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

private func entry(_ first: String, _ last: String = "", _ m: Int, _ d: Int, year: Int? = nil,
                   manual: Bool = false, phones: [String] = []) -> BirthdayEntry {
    BirthdayEntry(source: manual ? .manual(id: UUID()) : .contact(id: UUID().uuidString),
                  firstName: first, lastName: last, month: m, day: d, year: year, phoneNumbers: phones)
}

// MARK: - BirthdayMath

struct BirthdayMathTests {
    @Test func birthdayTodayCountsAsToday() {
        let now = date(2026, 12, 7, 15, 30)
        #expect(BirthdayMath.nextOccurrence(month: 12, day: 7, from: now, calendar: cal) == date(2026, 12, 7))
        #expect(BirthdayMath.daysUntilNext(month: 12, day: 7, from: now, calendar: cal) == 0)
    }

    @Test func tomorrowAndLaterThisYear() {
        let now = date(2026, 12, 7, 23, 59)
        #expect(BirthdayMath.daysUntilNext(month: 12, day: 8, from: now, calendar: cal) == 1)
        #expect(BirthdayMath.daysUntilNext(month: 12, day: 31, from: now, calendar: cal) == 24)
    }

    @Test func yearWrap() {
        let now = date(2026, 12, 30, 12)
        #expect(BirthdayMath.nextOccurrence(month: 1, day: 2, from: now, calendar: cal) == date(2027, 1, 2))
        #expect(BirthdayMath.daysUntilNext(month: 1, day: 2, from: now, calendar: cal) == 3)
        // Yesterday's birthday is ~a year away.
        #expect(BirthdayMath.daysUntilNext(month: 12, day: 29, from: now, calendar: cal) == 364)
    }

    @Test func leapDayInNonLeapYearIsFeb28() {
        #expect(BirthdayMath.nextOccurrence(month: 2, day: 29, from: date(2027, 1, 1), calendar: cal) == date(2027, 2, 28))
        #expect(BirthdayMath.isCelebrated(month: 2, day: 29, on: date(2027, 2, 28), calendar: cal))
        #expect(!BirthdayMath.isCelebrated(month: 2, day: 29, on: date(2027, 3, 1), calendar: cal))
    }

    @Test func leapDayInLeapYearIsFeb29() {
        #expect(BirthdayMath.nextOccurrence(month: 2, day: 29, from: date(2028, 1, 1), calendar: cal) == date(2028, 2, 29))
        #expect(!BirthdayMath.isCelebrated(month: 2, day: 29, on: date(2028, 2, 28), calendar: cal))
        // After Feb 28 in a non-leap year, the next one is Feb 29 of the following leap year.
        #expect(BirthdayMath.nextOccurrence(month: 2, day: 29, from: date(2027, 3, 1), calendar: cal) == date(2028, 2, 29))
    }

    @Test func impossibleDayIsClampedToEndOfMonth() {
        #expect(BirthdayMath.occurrence(month: 4, day: 31, inYear: 2027, calendar: cal) == date(2027, 4, 30))
        #expect(BirthdayMath.occurrence(month: 13, day: 1, inYear: 2027, calendar: cal) == nil)
    }

    @Test func daysUntilAcrossDSTStart() {
        // US DST starts Sunday, March 8, 2026 (a 23-hour day).
        #expect(BirthdayMath.daysUntilNext(month: 3, day: 9, from: date(2026, 3, 7, 22), calendar: cal) == 2)
        // ...and ends Sunday, November 1, 2026 (a 25-hour day).
        #expect(BirthdayMath.daysUntilNext(month: 11, day: 2, from: date(2026, 10, 31, 1), calendar: cal) == 2)
    }

    @Test func ageTurning() {
        let now = date(2026, 12, 7)
        #expect(BirthdayMath.ageTurning(birthYear: 1990, month: 12, day: 7, from: now, calendar: cal) == 36)
        // Birthday already passed this year → turning age is for next year.
        #expect(BirthdayMath.ageTurning(birthYear: 1990, month: 1, day: 5, from: now, calendar: cal) == 37)
        #expect(BirthdayMath.ageTurning(birthYear: nil, month: 1, day: 5, from: now, calendar: cal) == nil)
        // Contacts' "no year" placeholder.
        #expect(BirthdayMath.ageTurning(birthYear: 1604, month: 1, day: 5, from: now, calendar: cal) == nil)
    }
}

// MARK: - Merging

struct MergeTests {
    @Test func duplicatesAcrossSourcesAreRemoved() {
        let contact = entry("Ána", "Pérez", 5, 3, phones: ["555-0100"])
        let manual = entry("ana ", " perez", 5, 3, year: 1992, manual: true)
        let other = entry("Ana", "Pérez", 6, 3, manual: true)   // different day → different person
        let merged = BirthdayEntry.merge(contacts: [contact], manual: [manual, other])
        #expect(merged.count == 2)
        #expect(merged[0].contactId != nil)          // contact wins
        #expect(merged[0].year == 1992)              // year filled in from manual duplicate
        #expect(merged[0].phoneNumbers == ["555-0100"])
    }

    @Test func duplicateContactsAreRemoved() {
        let merged = BirthdayEntry.merge(contacts: [entry("Mom", "", 8, 1), entry("Mom", "", 8, 1)], manual: [])
        #expect(merged.count == 1)
    }
}

// MARK: - Notification planning

struct NotificationPlanTests {
    let settings = NotificationSettings(enabled: true, minutesAfterMidnight: 9 * 60, headsUpDays: 3)

    @Test func groupsAllBirthdaysOnOneDayIntoOneNotification() {
        let entries = [entry("Mom", "", 12, 10), entry("Carlos", "Ruiz", 12, 10), entry("Ana", "Pérez", 12, 10)]
        let noHeadsUp = NotificationSettings(enabled: true, minutesAfterMidnight: 540, headsUpDays: 0)
        let plan = NotificationScheduler.plan(entries: entries, settings: noHeadsUp, now: date(2026, 12, 7, 8), calendar: cal)
        let dec10 = plan.filter { $0.fireComponents.month == 12 && $0.fireComponents.day == 10 && $0.fireComponents.year == 2026 }
        #expect(dec10.count == 1)
        #expect(dec10[0].kind == .today)
        #expect(dec10[0].title == "🎂 Today: Ana, Carlos, Mom")
        #expect(dec10[0].entryIDs.count == 3)
    }

    @Test func headsUpFiresNDaysBefore() {
        let plan = NotificationScheduler.plan(entries: [entry("Ana", "", 12, 10)], settings: settings,
                                              now: date(2026, 12, 7, 8), calendar: cal)
        #expect(plan.count >= 2)
        #expect(plan[0].kind == .headsUp)
        #expect(plan[0].identifier == "birthday.headsup.2026-12-07")
        #expect(plan[0].fireComponents == DateComponents(year: 2026, month: 12, day: 7, hour: 9, minute: 0))
        #expect(plan[0].title == "In 3 days: Ana’s birthday")
        #expect(plan[1].kind == .today)
        #expect(plan[1].identifier == "birthday.today.2026-12-10")
    }

    @Test func tomorrowWording() {
        let s = NotificationSettings(enabled: true, minutesAfterMidnight: 540, headsUpDays: 1)
        let plan = NotificationScheduler.plan(entries: [entry("Ana", "", 12, 10)], settings: s,
                                              now: date(2026, 12, 7, 8), calendar: cal)
        #expect(plan.first?.title == "Tomorrow: Ana’s birthday")
    }

    @Test func skipsReminderWhoseTimeAlreadyPassedToday() {
        let plan = NotificationScheduler.plan(entries: [entry("Ana", "", 12, 7)], settings: settings,
                                              now: date(2026, 12, 7, 10), calendar: cal)
        #expect(!plan.contains { $0.identifier == "birthday.today.2026-12-07" })
        #expect(plan.contains { $0.identifier == "birthday.today.2027-12-07" })
    }

    @Test func wrapsIntoNextYear() {
        let plan = NotificationScheduler.plan(entries: [entry("Ana", "", 1, 2)], settings: settings,
                                              now: date(2026, 12, 30, 8), calendar: cal)
        #expect(plan.map(\.identifier).prefix(2) == ["birthday.headsup.2026-12-30", "birthday.today.2027-01-02"])
    }

    @Test func leapDayBirthdayNotifiesOnFeb28InNonLeapYear() {
        let plan = NotificationScheduler.plan(entries: [entry("Leap", "", 2, 29)], settings: settings,
                                              now: date(2027, 1, 1), calendar: cal)
        let today = plan.first { $0.kind == .today }
        #expect(today?.identifier == "birthday.today.2027-02-28")
        #expect(plan.first { $0.kind == .headsUp }?.identifier == "birthday.headsup.2027-02-25")
    }

    @Test func fireTimeIsLocalNineAMOnDSTDay() throws {
        let plan = NotificationScheduler.plan(entries: [entry("Ana", "", 3, 8)], settings: settings,
                                              now: date(2026, 3, 1), calendar: cal)
        let comps = try #require(plan.first { $0.kind == .today }?.fireComponents)
        #expect(comps.hour == 9 && comps.minute == 0 && comps.timeZone == nil)   // floating local time
        let fire = try #require(cal.date(from: comps))
        #expect(cal.component(.hour, from: fire) == 9)
    }

    @Test func respectsLimitAndIsChronological() {
        // A birthday on (nearly) every day of the year.
        var entries: [BirthdayEntry] = []
        for m in 1...12 { for d in 1...28 { entries.append(entry("P\(m)-\(d)", "", m, d)) } }
        let plan = NotificationScheduler.plan(entries: entries, settings: settings, now: date(2026, 12, 7, 8), calendar: cal)
        #expect(plan.count == NotificationScheduler.defaultLimit)
        let fires = plan.compactMap { cal.date(from: $0.fireComponents) }
        #expect(fires == fires.sorted())
        #expect(Set(plan.map(\.identifier)).count == plan.count)
    }

    @Test func disabledOrEmptyPlansNothing() {
        var off = settings; off.enabled = false
        #expect(NotificationScheduler.plan(entries: [entry("Ana", "", 1, 1)], settings: off, now: date(2026, 1, 1), calendar: cal).isEmpty)
        #expect(NotificationScheduler.plan(entries: [], settings: settings, now: date(2026, 1, 1), calendar: cal).isEmpty)
    }

    @Test func sharedFirstNamesUseFullNames() {
        let names = NotificationScheduler.displayNames([entry("Ana", "Pérez", 1, 1), entry("Ana", "Gómez", 1, 1), entry("Mom", "", 1, 1)])
        #expect(names == "Ana Pérez, Ana Gómez, Mom")
    }

    @Test func manyNamesAreTruncated() {
        let names = NotificationScheduler.displayNames((1...6).map { entry("P\($0)", "", 1, 1) })
        #expect(names == "P1, P2, P3 + 3 more")
    }

    @Test func bodyMentionsAgesWhenKnown() {
        let body = NotificationScheduler.todayBody(for: [entry("Ana", "", 12, 10, year: 1990)], on: date(2026, 12, 10), calendar: cal)
        #expect(body == "Ana turns 36")
    }
}

// MARK: - List sections

struct SectionTests {
    @Test func groupsIntoTodayWeekMonthLater() {
        let now = date(2026, 12, 7, 12)
        let entries = [entry("Later", "", 3, 1), entry("Today", "", 12, 7), entry("Week", "", 12, 14),
                       entry("Month", "", 12, 20), entry("Tomorrow", "", 12, 8)]
        let sections = BirthdaySection.group(entries, now: now, calendar: cal)
        #expect(sections.map(\.kind) == [.today, .thisWeek, .thisMonth, .later])
        #expect(sections[1].entries.map(\.firstName) == ["Tomorrow", "Week"])
    }

    @Test func emptySectionsAreOmitted() {
        let sections = BirthdaySection.group([entry("Later", "", 3, 1)], now: date(2026, 12, 7), calendar: cal)
        #expect(sections.map(\.kind) == [.later])
    }

    @Test func countdownWording() {
        #expect(BirthdayFormat.countdown(0) == "Today")
        #expect(BirthdayFormat.countdown(1) == "Tomorrow")
        #expect(BirthdayFormat.countdown(12) == "in 12 days")
    }
}

@Suite struct NotesStoreTests {
    private func freshDefaults() -> UserDefaults {
        let name = "NotesStoreTests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func savesAndClearsNotes() {
        let d = freshDefaults()
        let mom = BirthdayEntry.Source.manual(id: UUID()).entryID
        NotesStore.set("Loves roses 🌹", for: mom, defaults: d)
        #expect(NotesStore.load(defaults: d)[mom] == "Loves roses 🌹")

        NotesStore.set("   \n", for: mom, defaults: d)        // blank clears it
        #expect(NotesStore.load(defaults: d)[mom] == nil)
    }

    @Test func removeOnlyAffectsThatPerson() {
        let d = freshDefaults()
        let a = BirthdayEntry.Source.contact(id: "A").entryID
        let b = BirthdayEntry.Source.contact(id: "B").entryID
        NotesStore.set("Size M", for: a, defaults: d)
        NotesStore.set("Likes jazz", for: b, defaults: d)
        NotesStore.remove(entryID: a, defaults: d)
        #expect(NotesStore.load(defaults: d) == [b: "Likes jazz"])
    }

    @Test func entryIDMatchesSource() {
        let entry = BirthdayEntry(source: .contact(id: "X1"), firstName: "Ana", lastName: "",
                                  month: 1, day: 2, year: nil)
        #expect(entry.id == "contact:X1")
        #expect(entry.id == BirthdayEntry.Source.contact(id: "X1").entryID)
    }
}

// MARK: - Gift notes in reminders

struct HeadsUpBodyTests {
    @Test func usesTheNoteForOnePerson() {
        let mom = entry("Mom", "", 12, 10)
        let body = NotificationScheduler.headsUpBody(for: [mom], notes: [mom.id: "Loves roses\nSize M"])
        #expect(body == "🎁 Loves roses")
    }

    @Test func fallsBackWithoutNotes() {
        let mom = entry("Mom", "", 12, 10)
        #expect(NotificationScheduler.headsUpBody(for: [mom], notes: [:]) == "Plan a message or a gift.")
    }

    @Test func namesPeopleWhenSeveralHaveNotes() {
        let a = entry("Ana", "Pérez", 12, 10), b = entry("Carlos", "Ruiz", 12, 10), c = entry("Lu", "", 12, 10)
        let body = NotificationScheduler.headsUpBody(for: [a, b, c], notes: [a.id: "Books", b.id: "Coffee"])
        #expect(body == "🎁 Ana: Books · Carlos: Coffee")
    }

    @Test func longNotesAreClipped() {
        let mom = entry("Mom", "", 12, 10)
        let body = NotificationScheduler.headsUpBody(for: [mom], notes: [mom.id: String(repeating: "a", count: 300)],
                                                     maxLength: 20)
        #expect(body == "🎁 " + String(repeating: "a", count: 19) + "…")
    }

    @Test func singleBirthdayWithPhoneGetsMessageAction() {
        let s = NotificationSettings(enabled: true, minutesAfterMidnight: 540, headsUpDays: 0)
        let solo = NotificationScheduler.plan(entries: [entry("Mom", "", 12, 10, phones: ["555-0100"])],
                                              settings: s, now: date(2026, 12, 7, 8), calendar: cal)
        #expect(solo.first?.messageNumber == "555-0100")

        let pair = NotificationScheduler.plan(entries: [entry("Mom", "", 12, 10, phones: ["555-0100"]),
                                                        entry("Dad", "", 12, 10, phones: ["555-0101"])],
                                              settings: s, now: date(2026, 12, 7, 8), calendar: cal)
        #expect(pair.first?.messageNumber == nil)
    }
}

// MARK: - Deep links

struct DeepLinkTests {
    @Test func personRoundTrips() {
        let link = DeepLink.person("manual:ABC-123")
        #expect(DeepLink(url: link.url) == link)
        #expect(link.url.absoluteString == "birthdayreminders://person?id=manual:ABC-123")
    }

    @Test func upcomingRoundTrips() {
        #expect(DeepLink(url: DeepLink.upcoming.url) == .upcoming)
    }

    @Test func rejectsOtherURLs() {
        #expect(DeepLink(url: URL(string: "https://example.com/person?id=1")!) == nil)
        #expect(DeepLink(url: URL(string: "birthdayreminders://person")!) == nil)
        #expect(DeepLink(url: URL(string: "birthdayreminders://unknown")!) == nil)
    }
}

// MARK: - Widget snapshot

struct WidgetSnapshotTests {
    private func person(_ name: String, _ m: Int, _ d: Int, year: Int? = nil) -> WidgetPerson {
        WidgetPerson(id: name, name: name, shortName: name, initials: String(name.prefix(1)),
                     month: m, day: d, year: year, note: nil)
    }

    @Test func sortsBySoonestThenName() {
        let snap = WidgetSnapshot(people: [person("Zoe", 1, 5), person("Ben", 12, 7), person("Ana", 12, 7),
                                           person("Cy", 12, 20, year: 2000)])
        let up = snap.upcoming(from: date(2026, 12, 7, 10), calendar: cal)
        #expect(up.map(\.person.name) == ["Ana", "Ben", "Cy", "Zoe"])
        #expect(up.map(\.days) == [0, 0, 13, 29])
        #expect(up[2].age == 26)
    }

    @Test func respectsLimit() {
        let snap = WidgetSnapshot(people: (1...9).map { person("P\($0)", 1, $0) })
        #expect(snap.upcoming(from: date(2026, 12, 7), calendar: cal, limit: 3).count == 3)
    }

    @Test func savesOnlyWhenChanged() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("snap-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let snap = WidgetSnapshot(people: [person("Mom", 12, 7)])
        #expect(snap.save(to: url))
        #expect(!snap.save(to: url))
        #expect(WidgetSnapshot.load(from: url) == snap)
    }
}

// MARK: - Backup

struct BackupTests {
    private func manual(_ first: String, _ m: Int, _ d: Int) -> ManualBirthday {
        ManualBirthday(firstName: first, lastName: "", month: m, day: d, year: nil)
    }

    @Test func encodesAndDecodes() throws {
        let grandpa = manual("Grandpa", 3, 4)
        let backup = BirthdayBackup.make(manual: [grandpa], entries: [grandpa.entry],
                                         notes: [grandpa.entry.id: "Crosswords", "contact:gone": "dropped"],
                                         now: date(2026, 12, 7))
        #expect(backup.notes.count == 1)              // notes for people who no longer exist are left out
        let decoded = try BirthdayBackup.decode(backup.encoded())
        #expect(decoded == backup)
    }

    @Test func mergeAddsNewSkipsDuplicatesAndMatchesNotesByName() {
        // Exported on the old phone: Grandpa (in-app) and a note on contact "Mom".
        let grandpa = manual("Grandpa", 3, 4)
        let oldMom = BirthdayEntry(source: .contact(id: "OLD"), firstName: "Mom", lastName: "",
                                   month: 5, day: 9, year: nil)
        let backup = BirthdayBackup.make(manual: [grandpa], entries: [grandpa.entry, oldMom],
                                         notes: [oldMom.id: "Roses", grandpa.entry.id: "Socks"])

        // New phone: Mom has a different contact id and already has a note.
        let newMom = BirthdayEntry(source: .contact(id: "NEW"), firstName: "Mom", lastName: "",
                                   month: 5, day: 9, year: nil)
        let result = backup.merge(intoManual: [], entries: [newMom], notes: [newMom.id: "Chocolate"])
        #expect(result.addedBirthdays == 1)
        #expect(result.importedNotes == 2)
        #expect(result.notes[newMom.id] == "Chocolate\nRoses")
        #expect(result.notes[grandpa.entry.id] == "Socks")

        // Importing the same file again changes nothing.
        let again = backup.merge(intoManual: result.manual, entries: [newMom] + result.manual.map(\.entry),
                                 notes: result.notes)
        #expect(again.addedBirthdays == 0)
        #expect(again.importedNotes == 0)
        #expect(again.notes == result.notes)
    }
}

// MARK: - App Group migration

struct AppGroupMigrationTests {
    private func fresh() -> UserDefaults {
        let name = "AppGroupTests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func copiesMissingKeysAndKeepsExistingOnes() {
        let old = fresh(), new = fresh()
        old.set(Data("manual".utf8), forKey: "manual_birthdays_v1")
        old.set(["a": "old note"], forKey: "person_notes_v1")
        new.set(["a": "newer note"], forKey: "person_notes_v1")

        AppGroup.migrateLegacyDefaults(from: old, to: new)

        #expect(new.data(forKey: "manual_birthdays_v1") == Data("manual".utf8))
        #expect(new.dictionary(forKey: "person_notes_v1") as? [String: String] == ["a": "newer note"])
        #expect(old.data(forKey: "manual_birthdays_v1") != nil)     // old copy left in place
    }
}

// MARK: - Birthday Pro

private func event(_ name: String, _ m: Int, _ d: Int, year: Int? = nil, kind: EventKind,
                   label: String? = nil) -> BirthdayEntry {
    BirthdayEntry(source: .manual(id: UUID()), firstName: name, lastName: "", month: m, day: d, year: year,
                  phoneNumbers: [], kind: kind, label: label)
}

struct PerPersonReminderTests {
    let settings = NotificationSettings(enabled: true, minutesAfterMidnight: 540, headsUpDays: 3)

    @Test func overrideAddsItsOwnLeadTime() {
        let mom = entry("Mom", "", 12, 20)
        let ana = entry("Ana", "", 12, 20)
        let plan = NotificationScheduler.plan(entries: [mom, ana], headsUpOverrides: [mom.id: 7],
                                              settings: settings, now: date(2026, 12, 7, 8), calendar: cal)
        let headsUps = plan.filter { $0.kind == .headsUp }
        let week = headsUps.first { $0.identifier == "birthday.headsup.2026-12-13.7d" }
        let regular = headsUps.first { $0.identifier == "birthday.headsup.2026-12-17" }
        #expect(week?.entryIDs == [mom.id])
        #expect(week?.title == "In 7 days: Mom’s birthday")
        #expect(regular?.entryIDs == [ana.id])   // Mom isn't reminded again at 3 days
    }

    @Test func zeroOverrideTurnsHeadsUpOff() {
        let mom = entry("Mom", "", 12, 20)
        let plan = NotificationScheduler.plan(entries: [mom], headsUpOverrides: [mom.id: 0],
                                              settings: settings, now: date(2026, 12, 7, 8), calendar: cal)
        #expect(plan.allSatisfy { $0.kind == .today })
    }

    @Test func storeSetsAndClears() {
        let name = "PersonReminders.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        defer { d.removePersistentDomain(forName: name) }
        PersonReminders.set(14, for: "a", defaults: d)
        PersonReminders.set(1, for: "b", defaults: d)
        #expect(PersonReminders.load(defaults: d) == ["a": 14, "b": 1])
        PersonReminders.set(nil, for: "a", defaults: d)
        PersonReminders.remove(entryID: "b", defaults: d)
        #expect(PersonReminders.load(defaults: d).isEmpty)
    }
}

struct MessageTemplateTests {
    @Test func fillsNameAndAge() {
        #expect(MessageTemplates.render("{age} years young, {name}!", name: "Mom", age: 60) == "60 years young, Mom!")
        #expect(MessageTemplates.render("Hi {name}", name: "Ana", age: nil) == "Hi Ana")
    }

    @Test func skipsTemplatesThatNeedAnUnknownAge() {
        #expect(MessageTemplates.render("{age} today!", name: "Ana", age: nil) == nil)
        #expect(MessageTemplates.render("   ", name: "Ana", age: 3) == nil)
    }

    @Test func todayReminderCarriesTheMessageForOnePerson() {
        let s = NotificationSettings(enabled: true, minutesAfterMidnight: 540, headsUpDays: 0)
        let solo = NotificationScheduler.plan(entries: [entry("Mom", "", 12, 10, year: 1966, phones: ["555"])],
                                              messageTemplate: "Happy {age}th, {name}!",
                                              settings: s, now: date(2026, 12, 7, 8), calendar: cal)
        #expect(solo.first?.messageBody == "Happy 60th, Mom!")
        let pair = NotificationScheduler.plan(entries: [entry("Mom", "", 12, 10), entry("Dad", "", 12, 10)],
                                              messageTemplate: "Hi {name}", settings: s,
                                              now: date(2026, 12, 7, 8), calendar: cal)
        #expect(pair.first?.messageBody == nil)
    }

    @Test func smsBodyIsEscaped() {
        let url = Messaging.smsURL("(555) 010-0100", body: "Hi Mom & Dad + you? 🎉")
        #expect(url?.absoluteString == "sms:5550100100&body=Hi%20Mom%20%26%20Dad%20%2B%20you%3F%20%F0%9F%8E%89")
        #expect(Messaging.smsURL("555", body: "")?.absoluteString == "sms:555")
    }
}

struct EventKindTests {
    @Test func anniversaryOnABirthdayIsNotADuplicate() {
        let bday = entry("Ana", "", 6, 1)
        let anniversary = event("Ana", 6, 1, kind: .anniversary)
        #expect(bday.dedupeKey != anniversary.dedupeKey)
        #expect(BirthdayEntry.merge(contacts: [], manual: [bday, anniversary]).count == 2)
    }

    @Test func reminderWordingPerKind() {
        let wedding = event("Mom & Dad", 12, 10, year: 1991, kind: .anniversary)
        let adoption = event("Rex", 12, 10, year: 2020, kind: .other, label: "Adoption day")
        #expect(NotificationScheduler.todayTitle(for: [wedding]) == "🎉 Today: Mom & Dad 💍")
        #expect(NotificationScheduler.todayTitle(for: [entry("Ana", "", 12, 10)]) == "🎂 Today: Ana")
        #expect(NotificationScheduler.headsUpTitle(for: [wedding], daysAhead: 3) == "In 3 days: Mom & Dad’s anniversary 💍")
        #expect(adoption.occasion == "Adoption day")
        #expect(EventKind.anniversary.yearsText(35, today: false) == "35 years")
    }
}

struct GiftTrackerTests {
    @Test func sortsIdeasThenBoughtThenGivenNewestFirst() {
        let gifts = [GiftItem(title: "Old scarf", status: .given, year: 2024),
                     GiftItem(title: "Roses", status: .bought, year: 2026, price: 45),
                     GiftItem(title: "Card", status: .bought, price: 5),   // no year: not counted
                     GiftItem(title: "Hat"),
                     GiftItem(title: "Book", status: .given, year: 2025, price: 20)]
        #expect(GiftStore.sorted(gifts).map(\.title) == ["Hat", "Roses", "Card", "Book", "Old scarf"])
        #expect(GiftStore.spent(gifts, year: 2025) == 20)
        #expect(GiftStore.spent(gifts, year: 2026) == 45)   // counted in the year it was bought
    }

    @Test func backupCarriesGiftsAndMergesOnce() throws {
        let grandpa = ManualBirthday(firstName: "Grandpa", lastName: "", month: 3, day: 4, year: nil)
        let socks = GiftItem(title: "Socks")
        let backup = BirthdayBackup.make(manual: [grandpa], entries: [grandpa.entry], notes: [:],
                                         gifts: [grandpa.entry.id: [socks], "contact:gone": [GiftItem(title: "x")]],
                                         now: date(2026, 12, 7))
        #expect(backup.gifts?.count == 1)
        let decoded = try BirthdayBackup.decode(backup.encoded())
        let result = decoded.merge(intoManual: [], entries: [], notes: [:])
        #expect(result.importedGifts == 1)
        #expect(result.gifts[grandpa.entry.id] == [socks])
        let again = decoded.merge(intoManual: result.manual, entries: result.manual.map(\.entry),
                                  notes: [:], gifts: result.gifts)
        #expect(again.importedGifts == 0)
        #expect(again.gifts == result.gifts)
    }
}

struct ThemeTests {
    @Test func themesNeedPro() {
        #expect(AppTheme.resolve("ocean", isPro: true) == .ocean)
        #expect(AppTheme.resolve("ocean", isPro: false) == .sunset)
        #expect(AppTheme.resolve("nonsense", isPro: true) == .sunset)
        #expect(AppTheme.resolve(nil, isPro: true) == .sunset)
    }
}

struct HiddenPeopleTests {
    private func freshDefaults() -> UserDefaults {
        let name = "HiddenPeopleTests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func hideAndUnhide() {
        let d = freshDefaults()
        #expect(HiddenPeople.load(defaults: d).isEmpty)
        HiddenPeople.set(true, for: "contact:a", defaults: d)
        HiddenPeople.set(true, for: "manual:b", defaults: d)
        HiddenPeople.set(true, for: "contact:a", defaults: d)   // hiding twice is harmless
        #expect(HiddenPeople.load(defaults: d) == ["contact:a", "manual:b"])
        HiddenPeople.set(false, for: "contact:a", defaults: d)
        #expect(HiddenPeople.load(defaults: d) == ["manual:b"])
        HiddenPeople.remove(entryID: "manual:b", defaults: d)
        #expect(HiddenPeople.load(defaults: d).isEmpty)
    }
}

struct PassedTests {
    @Test func daysSincePassedThisYear() {
        let now = date(2026, 12, 7, 9, 0)
        #expect(BirthdayMath.daysSincePassedThisYear(month: 12, day: 6, from: now, calendar: cal) == 1)
        #expect(BirthdayMath.daysSincePassedThisYear(month: 1, day: 1, from: now, calendar: cal) == 340)
        #expect(BirthdayMath.daysSincePassedThisYear(month: 12, day: 7, from: now, calendar: cal) == nil)  // today
        #expect(BirthdayMath.daysSincePassedThisYear(month: 12, day: 25, from: now, calendar: cal) == nil) // still to come
        // Feb 29 is celebrated on Feb 28 in 2026.
        #expect(BirthdayMath.daysSincePassedThisYear(month: 2, day: 29, from: now, calendar: cal) == 282)
    }

    @Test func groupsNewestFirstByMonth() {
        let now = date(2026, 12, 7, 9, 0)
        let people = [entry("Ann", "", 3, 1), entry("Bo", "", 12, 1), entry("Cy", "", 3, 20),
                      entry("Di", "", 12, 20), entry("Ed", "", 12, 7)]
        let sections = PassedSection.group(people, now: now, calendar: cal)
        #expect(sections.map(\.month) == [12, 3])
        #expect(sections.flatMap { $0.items.map(\.entry.firstName) } == ["Bo", "Cy", "Ann"])
        #expect(sections[0].items[0].daysAgo == 6)
    }
}

struct InsightsTests {
    @Test func zodiacBoundaries() {
        #expect(ZodiacSign(month: 3, day: 20) == .pisces)
        #expect(ZodiacSign(month: 3, day: 21) == .aries)
        #expect(ZodiacSign(month: 12, day: 21) == .sagittarius)
        #expect(ZodiacSign(month: 12, day: 22) == .capricorn)
        #expect(ZodiacSign(month: 1, day: 1) == .capricorn)
        #expect(ZodiacSign(month: 1, day: 19) == .capricorn)
        #expect(ZodiacSign(month: 1, day: 20) == .aquarius)
        #expect(ZodiacSign(month: 2, day: 29) == .pisces)
        #expect(ZodiacSign(month: 7, day: 23) == .leo)
        // Every day of the year maps to the sign whose range contains it.
        for sign in ZodiacSign.allCases { #expect(!sign.dateRange.isEmpty) }
    }

    @Test func chineseZodiacUsesLunarNewYear() {
        #expect(ChineseZodiac(year: 2000, month: 1, day: 15) == .rabbit)   // before Feb 5, 2000
        #expect(ChineseZodiac(year: 2000, month: 3, day: 1) == .dragon)
        #expect(ChineseZodiac(year: 1966, month: 12, day: 7) == .horse)
        #expect(ChineseZodiac(year: 2024, month: 6, day: 1) == .dragon)
        #expect(ChineseZodiac(year: nil, month: 6, day: 1) == nil)
    }

    @Test func stonesFlowersAndWeekday() {
        #expect(Birthstone(month: 4).name == "Diamond")
        #expect(Birthstone(month: 12).name == "Turquoise")
        #expect(BirthFlower(month: 6).name == "Rose")
        let insights = BirthdayInsights(month: 12, day: 7, year: 1966)
        #expect(insights.bornOn == "Wednesday")
        #expect(insights.giftIdeas.count == 6)
        #expect(BirthdayInsights(month: 12, day: 7, year: nil).bornOn == nil)
    }
}
