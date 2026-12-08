//
//  SettingsView.swift
//  Birthday
//

import SwiftUI

struct SettingsView: View {
    @Environment(BirthdayStore.self) private var store
    @Environment(\.openURL) private var openURL
    @Environment(\.appTheme) private var theme

    @AppStorage(NotificationSettings.enabledKey) private var enabled = true
    @AppStorage(NotificationSettings.minutesKey) private var minutes = NotificationSettings.defaultMinutes
    @AppStorage(NotificationSettings.headsUpKey) private var headsUpDays = NotificationSettings.defaultHeadsUpDays

    @State private var authorization: NotificationScheduler.Authorization = .authorized
    @State private var pendingCount = 0
    @State private var testMessage: String?
    @State private var exportDocument: BackupDocument?
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var backupMessage: String?
    @State private var restoreMessage: String?
    @Environment(Purchases.self) private var purchases

    var body: some View {
        NavigationStack {
            Form {
                ProSettingsSection()

                Section {
                    Toggle(isOn: $enabled) {
                        Label("Birthday reminders", systemImage: "bell.badge.fill")
                    }
                    if enabled {
                        DatePicker(selection: timeBinding, displayedComponents: .hourAndMinute) {
                            Label("Reminder time", systemImage: "clock")
                        }
                        Picker(selection: $headsUpDays) {
                            ForEach(NotificationSettings.headsUpChoices, id: \.self) { days in
                                Text(NotificationSettings.headsUpLabel(days)).tag(days)
                            }
                        } label: {
                            Label("Heads-up", systemImage: "calendar.badge.clock")
                        }
                        // A menu picker keeps the tint it was drawn with; rebuild it when the theme changes.
                        .id(theme)
                    }
                } header: {
                    Text("Notifications")
                } footer: {
                    Text("One reminder on each birthday morning, combining everyone celebrating that day.")
                }

                if enabled && authorization == .denied {
                    Section {
                        Label("Notifications are turned off for Birthday in iOS Settings.", systemImage: "bell.slash")
                            .foregroundStyle(.secondary)
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                        }
                    }
                }

                Section {
                    Button { Task { await sendTest() } } label: {
                        Label("Send test notification", systemImage: "paperplane")
                    }
                    .disabled(!enabled)
                    if let testMessage {
                        Text(testMessage).font(.footnote).foregroundStyle(.secondary)
                    }
                } footer: {
                    if enabled && authorization == .authorized {
                        Text("\(pendingCount) upcoming reminders scheduled.")
                    }
                }

                Section {
                    Button { prepareExport() } label: {
                        Label("Export Backup", systemImage: "square.and.arrow.up")
                    }
                    Button { showImporter = true } label: {
                        Label("Import Backup", systemImage: "square.and.arrow.down")
                    }
                    if let backupMessage {
                        Text(backupMessage).font(.footnote).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("Saves your “In App Only” birthdays, notes and gift lists to a file you keep, for example in iCloud Drive. Birthdays in Contacts are already backed up by Contacts.")
                }

                TipJarSection()

                Section {
                    Button { Task { restoreMessage = await restore() } } label: {
                        Label("Restore Purchases", systemImage: "arrow.clockwise")
                    }
                    if let restoreMessage {
                        Text(restoreMessage).font(.footnote).foregroundStyle(.secondary)
                    }
                }

                Section {
                    Label("Everything stays on this iPhone. No accounts, no tracking. Purchases are handled by Apple.", systemImage: "lock.shield")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    LabeledContent("Version", value: appVersion)
                } header: {
                    Text("Privacy")
                }
            }
            .navigationTitle("Settings")
            .task { await refreshStatus() }
            .onChange(of: enabled) { _, isOn in
                Task {
                    if isOn { await NotificationScheduler.requestAuthorizationIfNeeded() }
                    await applyChanges()
                }
            }
            .onChange(of: minutes) { Task { await applyChanges() } }
            .onChange(of: headsUpDays) { Task { await applyChanges() } }
            .fileExporter(isPresented: $showExporter, document: exportDocument, contentType: .json,
                          defaultFilename: backupFilename) { result in
                switch result {
                case .success: backupMessage = String(localized: "Backup saved.")
                case .failure: backupMessage = String(localized: "Couldn’t save the backup.")
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                Task { await importBackup(result) }
            }
        }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private var timeBinding: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (c.hour ?? 9) * 60 + (c.minute ?? 0)
        }
    }

    private func applyChanges() async {
        await store.rescheduleNotifications()
        await refreshStatus()
    }

    private func refreshStatus() async {
        authorization = await NotificationScheduler.authorization()
        pendingCount = await NotificationScheduler.pendingCount()
    }

    // MARK: - Backup

    private var backupFilename: String {
        String(localized: "Birthday Backup \(Date().formatted(.iso8601.year().month().day()))")
    }

    private func prepareExport() {
        let backup = BirthdayBackup.make(manual: ManualStore.load(), entries: store.allEntries,
                                         notes: store.notes, gifts: store.allGifts)
        do {
            exportDocument = BackupDocument(data: try backup.encoded())
            showExporter = true
        } catch {
            backupMessage = String(localized: "Couldn’t create the backup.")
        }
    }

    private func importBackup(_ result: Result<URL, Error>) async {
        guard case .success(let url) = result else { return }
        let didAccess = url.startAccessingSecurityScopedResource()
        defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), let backup = try? BirthdayBackup.decode(data) else {
            backupMessage = String(localized: "That file isn’t a Birthday backup.")
            return
        }
        let merged = backup.merge(intoManual: ManualStore.load(), entries: store.allEntries,
                                  notes: store.notes, gifts: store.allGifts)
        if merged.addedBirthdays > 0 { ManualStore.save(merged.manual) }
        if merged.importedGifts > 0 { store.replaceGifts(merged.gifts) }
        await store.replaceNotes(merged.notes)
        await store.reload()
        backupMessage = String(localized: "Imported \(merged.addedBirthdays) birthdays and \(merged.importedNotes) notes.")
    }

    private func restore() async -> String {
        await purchases.restore()
            ? String(localized: "Birthday Pro is restored.")
            : String(localized: "No Birthday Pro purchase found for this Apple Account.")
    }

    private func sendTest() async {
        guard await NotificationScheduler.requestAuthorizationIfNeeded() else {
            await refreshStatus()
            testMessage = String(localized: "Allow notifications in iOS Settings first.")
            return
        }
        do {
            try await NotificationScheduler.sendTest(entries: store.entries)
            testMessage = String(localized: "Sent — it will appear in about 5 seconds.")
        } catch {
            testMessage = String(localized: "Couldn’t send the test notification.")
        }
        await applyChanges()
    }
}
