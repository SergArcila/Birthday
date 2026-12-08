//
//  SettingsView.swift
//  Birthday
//

import SwiftUI

struct SettingsView: View {
    @Environment(BirthdayStore.self) private var store
    @Environment(\.openURL) private var openURL

    @AppStorage(NotificationSettings.enabledKey) private var enabled = true
    @AppStorage(NotificationSettings.minutesKey) private var minutes = NotificationSettings.defaultMinutes
    @AppStorage(NotificationSettings.headsUpKey) private var headsUpDays = NotificationSettings.defaultHeadsUpDays

    @State private var authorization: NotificationScheduler.Authorization = .authorized
    @State private var pendingCount = 0
    @State private var testMessage: String?

    var body: some View {
        NavigationStack {
            Form {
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
                                Text(headsUpLabel(days)).tag(days)
                            }
                        } label: {
                            Label("Heads-up", systemImage: "calendar.badge.clock")
                        }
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
                    Label("Everything stays on this iPhone. No accounts, no tracking, no network.", systemImage: "lock.shield")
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

    private func headsUpLabel(_ days: Int) -> String {
        switch days {
        case 0: return String(localized: "Off")
        case 1: return String(localized: "1 day before")
        case 7: return String(localized: "1 week before")
        default: return String(localized: "\(days) days before")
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
