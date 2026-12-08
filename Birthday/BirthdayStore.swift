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

@MainActor
@Observable
final class BirthdayStore {
    nonisolated static let refreshTaskIdentifier = "SergioArcila.Birthday.refresh"

    private(set) var entries: [BirthdayEntry] = []
    private(set) var isLoading = false
    private(set) var hasLoaded = false
    private(set) var contactsDenied = false
    /// "Now" used by the UI; bumped on reload and at midnight / time changes so "Today" stays correct.
    private(set) var now = Date()
    /// Notes / gift ideas per person, keyed by `BirthdayEntry.id`.
    private(set) var notes: [String: String] = NotesStore.load()

    @ObservationIgnored private var needsAnotherReload = false
    @ObservationIgnored private var isRequestingNotifications = false
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init() {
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
            let manual = ManualStore.load().map(\.entry)
            let contacts = await loadContacts(prompt: promptForPermissions)
            entries = BirthdayEntry.merge(contacts: contacts, manual: manual)
            notes = NotesStore.load()
            hasLoaded = true
            await rescheduleNotifications()
        } while needsAnotherReload
        isLoading = false

        // Ask for notifications only after the Contacts question has been answered, so the
        // user isn't hit with two prompts before seeing anything. This runs outside the
        // loading section: waiting on the user's answer must never block later reloads.
        if promptForPermissions, !isRequestingNotifications,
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

    private func loadContacts(prompt: Bool) async -> [BirthdayEntry] {
        if ContactsProvider.authorizationStatus == .notDetermined, prompt {
            _ = try? await ContactsProvider.requestAccess()
        }
        contactsDenied = [.denied, .restricted].contains(ContactsProvider.authorizationStatus)
        guard ContactsProvider.hasAccess else { return [] }
        return (try? await ContactsProvider.fetchBirthdays()) ?? []
    }

    // MARK: - Notes

    func note(for entry: BirthdayEntry) -> String { notes[entry.id] ?? "" }

    func setNote(_ text: String, for entry: BirthdayEntry) {
        notes = NotesStore.set(text, for: entry.id)
    }

    // MARK: - Notifications

    @discardableResult
    func rescheduleNotifications() async -> Int {
        await NotificationScheduler.reschedule(entries: entries)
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
