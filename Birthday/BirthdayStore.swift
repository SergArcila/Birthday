//
//  BirthdayStore.swift
//  Birthday
//
//  Single source of truth: loads Contacts + manual entries, merges them, and keeps the
//  notification schedule in sync whenever anything changes.
//

import Foundation
import Contacts
import UIKit
import BackgroundTasks
import Observation
import WidgetKit

@MainActor
@Observable
final class BirthdayStore {
    nonisolated static let refreshTaskIdentifier = "SergioArcila.Birthday.refresh"

    /// Everyone, including people you've hidden.
    private(set) var allEntries: [BirthdayEntry] = []
    /// People you've hidden (entry ids): no reminders, not in Upcoming, the calendar or the widget.
    private(set) var hiddenIDs: Set<String> = HiddenPeople.load()
    /// Everyone you haven't hidden. This is what the lists, reminders and widget use.
    var entries: [BirthdayEntry] { allEntries.filter { !hiddenIDs.contains($0.id) } }
    /// Hidden people, A–Z.
    var hiddenEntries: [BirthdayEntry] {
        allEntries.filter { hiddenIDs.contains($0.id) }
            .sorted { $0.fullName.localizedStandardCompare($1.fullName) == .orderedAscending }
    }
    private(set) var isLoading = false
    private(set) var hasLoaded = false
    private(set) var contactsDenied = false
    /// "Now" used by the UI; bumped on reload and at midnight / time changes so "Today" stays correct.
    private(set) var now = Date()
    /// Notes / gift ideas per person, keyed by `BirthdayEntry.id`.
    private(set) var notes: [String: String] = [:]
    /// Birthday Pro: gift lists, keyed by entry id.
    private(set) var allGifts: [String: [GiftItem]] = GiftStore.load()
    /// Birthday Pro: per-person heads-up lead times, keyed by entry id.
    private(set) var headsUpOverrides: [String: Int] = PersonReminders.load()
    /// Named contacts that have no birthday yet (for the "Missing birthdays" screen).
    private(set) var missingBirthdays: [MissingBirthdayContact] = []

    @ObservationIgnored private var needsAnotherReload = false
    @ObservationIgnored private var isRequestingNotifications = false
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var noteSyncTask: Task<Void, Never>?

    init() {
        AppGroup.migrateLegacyDefaults()
        notes = NotesStore.load()
        let center = NotificationCenter.default
        let reloadNames: [Notification.Name] = [.CNContactStoreDidChange, ManualStore.didChange]
        for name in reloadNames {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in await self?.reload() }
            })
        }
        // Midnight, DST and time-zone changes: refresh "today" and rebuild the schedule.
        let timeNames: [Notification.Name] = [UIApplication.significantTimeChangeNotification,
                                              .NSSystemTimeZoneDidChange]
        for name in timeNames {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.now = Date()
                    await self?.rescheduleNotifications()
                }
            })
        }
    }

    // MARK: - Loading

    /// Reloads contacts + manual entries and reschedules reminders.
    /// - Parameter promptForPermissions: when true (foreground), may show the Contacts and,
    ///   afterwards, the Notifications permission prompts. Background refreshes never prompt.
    func reload(promptForPermissions: Bool = true) async {
        if isLoading { needsAnotherReload = true; return }
        isLoading = true

        repeat {
            needsAnotherReload = false
            now = Date()
            #if DEBUG
            if DemoData.isEnabled {
                allEntries = DemoData.entries(now: now)
                missingBirthdays = DemoData.missing
                notes = DemoData.notes
                allGifts = DemoData.gifts(now: now)
                updateWidget()
                hasLoaded = true
                continue
            }
            #endif
            let manual = ManualStore.load().map(\.entry)
            let scan = await loadContacts(prompt: promptForPermissions)
            allEntries = BirthdayEntry.merge(contacts: scan.birthdays, manual: manual)
            missingBirthdays = scan.missing
            notes = NotesStore.load()
            updateWidget()
            hasLoaded = true
            await rescheduleNotifications()
        } while needsAnotherReload
        isLoading = false

        // Ask for notifications only after the Contacts question has been answered, so the
        // user isn't hit with two prompts before seeing anything. This runs outside the
        // loading section: waiting on the user's answer must never block later reloads.
        if promptForPermissions, !isRequestingNotifications, !DemoData.isEnabled,
           NotificationSettings.load().enabled,
           ContactsProvider.authorizationStatus != .notDetermined,
           await NotificationScheduler.authorization() == .notDetermined {
            isRequestingNotifications = true
            defer { isRequestingNotifications = false }
            if await NotificationScheduler.requestAuthorizationIfNeeded() {
                await rescheduleNotifications()
            }
        }
    }

    private func loadContacts(prompt: Bool) async -> ContactsProvider.Scan {
        if ContactsProvider.authorizationStatus == .notDetermined, prompt {
            _ = try? await ContactsProvider.requestAccess()
        }
        contactsDenied = [.denied, .restricted].contains(ContactsProvider.authorizationStatus)
        guard ContactsProvider.hasAccess else { return ContactsProvider.Scan() }
        return (try? await ContactsProvider.fetchBirthdays()) ?? ContactsProvider.Scan()
    }

    // MARK: - Notes

    func note(for entry: BirthdayEntry) -> String { notes[entry.id] ?? "" }

    func setNote(_ text: String, for entry: BirthdayEntry) {
        notes = NotesStore.set(text, for: entry.id)
        // Notes show up in heads-up reminders and the widget; sync once typing pauses.
        noteSyncTask?.cancel()
        noteSyncTask = Task {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            updateWidget()
            await rescheduleNotifications()
        }
    }

    /// Replaces all notes (used by backup import).
    func replaceNotes(_ newNotes: [String: String]) async {
        NotesStore.save(newNotes)
        notes = newNotes
        updateWidget()
        await rescheduleNotifications()
    }

    // MARK: - Gift tracker (Pro)

    func gifts(for entry: BirthdayEntry) -> [GiftItem] { allGifts[entry.id] ?? [] }

    func setGifts(_ gifts: [GiftItem], for entry: BirthdayEntry) {
        allGifts = GiftStore.set(gifts, for: entry.id)
    }

    /// Replaces all gift lists (used by backup import).
    func replaceGifts(_ gifts: [String: [GiftItem]]) {
        GiftStore.save(gifts)
        allGifts = GiftStore.load()
    }

    // MARK: - Per-person reminders (Pro)

    /// nil = use the app-wide heads-up setting.
    func headsUpOverride(for entry: BirthdayEntry) -> Int? { headsUpOverrides[entry.id] }

    func setHeadsUpOverride(_ days: Int?, for entry: BirthdayEntry) async {
        headsUpOverrides = PersonReminders.set(days, for: entry.id)
        await rescheduleNotifications()
    }

    // MARK: - Hidden people

    func isHidden(_ entry: BirthdayEntry) -> Bool { hiddenIDs.contains(entry.id) }

    func setHidden(_ hidden: Bool, for entry: BirthdayEntry) async {
        if DemoData.isEnabled {
            if hidden { hiddenIDs.insert(entry.id) } else { hiddenIDs.remove(entry.id) }
        } else {
            hiddenIDs = HiddenPeople.set(hidden, for: entry.id)
        }
        updateWidget()
        await rescheduleNotifications()
    }

    // MARK: - Widget

    /// Writes the widget's copy of everyone's birthday and asks WidgetKit to refresh if it changed.
    private func updateWidget() {
        let people = entries.map { e in
            WidgetPerson(id: e.id, name: e.fullName, shortName: e.shortName, initials: e.initials,
                         month: e.month, day: e.day, year: e.year,
                         note: NotesStore.firstLine(notes[e.id]),
                         kind: e.kind == .birthday ? nil : e.kind)
        }
        if WidgetSnapshot(people: people).save() {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // MARK: - Notifications

    @discardableResult
    func rescheduleNotifications() async -> Int {
        if DemoData.isEnabled { return 0 }   // screenshots only: never schedule sample reminders
        // Per-person reminders are a Pro feature; without Pro everyone uses the app-wide setting.
        let pro = ProStatus.isUnlocked
        return await NotificationScheduler.reschedule(entries: entries, notes: notes,
                                                      headsUpOverrides: pro ? headsUpOverrides : [:],
                                                      messageTemplate: pro ? MessageTemplates.load().first : nil)
    }

    // MARK: - Background refresh

    /// Ask iOS to wake the app periodically so the rolling notification window never runs dry.
    nonisolated static func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 12 * 60 * 60)
        try? BGTaskScheduler.shared.submit(request)   // fails harmlessly on the Simulator
    }

    /// Work done by the BGAppRefreshTask.
    func backgroundRefresh() async {
        Self.scheduleBackgroundRefresh()
        await reload(promptForPermissions: false)
    }
}
