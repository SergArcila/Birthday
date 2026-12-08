//
//  BirthdayDetailView.swift
//  Birthday
//

import SwiftUI

struct BirthdayDetailView: View {
    let entryID: String

    @Environment(BirthdayStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @Environment(\.openURL) private var openURL
    @State private var editingManual: ManualBirthday?
    @State private var editingContact: ContactID?
    @State private var noteDraft = ""
    @FocusState private var noteFocused: Bool

    var body: some View {
        if let entry = store.allEntries.first(where: { $0.id == entryID }) {
            content(entry)
        } else {
            ContentUnavailableView("Birthday removed", systemImage: "person.crop.circle.badge.xmark")
        }
    }

    private func content(_ entry: BirthdayEntry) -> some View {
        let days = entry.daysUntilNext(from: store.now)
        return List {
            Section {
                header(entry, days: days)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }

            Section {
                TextField("Gift ideas, favorite things, sizes…", text: $noteDraft, axis: .vertical)
                    .lineLimit(3...12)
                    .focused($noteFocused)
                    .onChange(of: noteDraft) { _, text in
                        if text != store.note(for: entry) { store.setNote(text, for: entry) }
                    }
            } header: {
                Label("Notes & Gift Ideas", systemImage: "gift")
            } footer: {
                Text("Saved only on this iPhone. Not added to Contacts.")
            }

            if purchases.isPro {
                GiftTrackerSection(entry: entry)
            } else {
                Section {
                    ProTeaserRow(title: "Gift tracker",
                                 detail: "Keep ideas, mark gifts as bought or given, and see what you gave last year.",
                                 icon: "checklist")
                }
            }

            if entry.kind == .birthday {
                BirthdayInsightsRow(entry: entry)
            }

            remindersSection(entry)

            hideSection(entry)

            Section {
                LabeledContent(entry.occasion, value: birthdayText(entry))
                if let next = entry.nextOccurrence(from: store.now) {
                    LabeledContent("Next", value: BirthdayFormat.longDay(next))
                }
                if let age = entry.ageTurning(from: store.now) {
                    if entry.kind == .birthday {
                        LabeledContent(days == 0 ? "Turns today" : "Turns", value: "\(age)")
                    } else {
                        LabeledContent("Years", value: "\(age)")
                    }
                }
                LabeledContent("Saved in", value: entry.isManual ? String(localized: "This app") : String(localized: "Contacts"))
            }

            if entry.phoneNumbers.count > 1 {
                Section("Phone") {
                    ForEach(entry.phoneNumbers, id: \.self) { number in
                        HStack {
                            Text(number)
                            Spacer()
                            if let url = Messaging.smsURL(number) {
                                Button { openURL(url) } label: { Image(systemName: "message.fill") }
                                    .buttonStyle(.borderless)
                                    .accessibilityLabel("Message \(number)")
                            }
                        }
                    }
                }
            }
        }
        .contentMargins(.top, 0, for: .scrollContent)
        .scrollDismissesKeyboard(.interactively)
        .task(id: entry.id) { noteDraft = store.note(for: entry) }
        .toolbar {
            if noteFocused {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { noteFocused = false }
                }
            }
        }
        .navigationTitle(entry.firstName.isEmpty ? entry.fullName : entry.firstName)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingManual) { EditManualBirthdayView(item: $0) }
        .sheet(item: $editingContact, onDismiss: { Task { await store.reload() } }) {
            ContactBirthdayEditorView(contactId: $0.id)
        }
    }

    @ViewBuilder
    private func remindersSection(_ entry: BirthdayEntry) -> some View {
        Section {
            if purchases.isPro {
                Picker(selection: headsUpBinding(entry)) {
                    Text("Same as Settings (\(NotificationSettings.headsUpLabel(NotificationSettings.load().headsUpDays)))")
                        .tag(Int?.none)
                    ForEach(PersonReminders.choices, id: \.self) { days in
                        Text(NotificationSettings.headsUpLabel(days)).tag(Int?.some(days))
                    }
                } label: {
                    Label("Heads-up", systemImage: "bell.badge")
                }
            } else {
                ProTeaserRow(title: "Per-person reminders",
                             detail: "Get an earlier heads-up for this person.",
                             icon: "bell.badge")
            }
        } header: {
            Text("Reminders")
        } footer: {
            if purchases.isPro {
                Text("Only for \(entry.shortName). Everyone else uses the heads-up in Settings.")
            }
        }
    }

    private func hideSection(_ entry: BirthdayEntry) -> some View {
        let hidden = store.isHidden(entry)
        return Section {
            Button {
                Task { await store.setHidden(!hidden, for: entry) }
            } label: {
                Label(hidden ? "Unhide \(entry.shortName)" : "Hide \(entry.shortName)",
                      systemImage: hidden ? "eye" : "eye.slash")
            }
        } footer: {
            Text(hidden
                 ? "Hidden: no reminders, and not shown in Upcoming, Calendar or the widget."
                 : "Hide someone to stop their reminders and keep them out of Upcoming, Calendar and the widget.")
        }
    }

    private func headsUpBinding(_ entry: BirthdayEntry) -> Binding<Int?> {
        Binding {
            store.headsUpOverride(for: entry)
        } set: { days in
            Task { await store.setHeadsUpOverride(days, for: entry) }
        }
    }

    private func header(_ entry: BirthdayEntry, days: Int) -> some View {
        VStack(spacing: 14) {
            AvatarView(entry: entry, size: 112)
            VStack(spacing: 4) {
                Text(entry.fullName)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                Text(countdownText(days, entry: entry))
                    .font(.headline)
                    .foregroundStyle(days == 0 ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            }

            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    messageButton(entry)
                    actionButton("Call", systemImage: "phone.fill",
                                 url: entry.phoneNumbers.first.flatMap(Messaging.telURL))
                    Button { edit(entry) } label: {
                        actionLabel("Edit", systemImage: "pencil")
                    }
                    .buttonStyle(.glass)
                }
            }
            if entry.phoneNumbers.isEmpty {
                Text(entry.isManual
                     ? LocalizedStringKey("Tap Edit to add a phone number, then message or call from here.")
                     : "Add a phone number in Contacts to message or call from here.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    /// With Pro and templates: a menu of ready-made messages; otherwise opens a blank message.
    @ViewBuilder
    private func messageButton(_ entry: BirthdayEntry) -> some View {
        let number = entry.phoneNumbers.first
        let messages = purchases.isPro ? MessageTemplates.messages(for: entry, now: store.now) : []
        if let number, !messages.isEmpty {
            Menu {
                ForEach(messages, id: \.self) { text in
                    Button(text) { if let url = Messaging.smsURL(number, body: text) { openURL(url) } }
                }
                Divider()
                Button("Blank Message", systemImage: "square.and.pencil") {
                    if let url = Messaging.smsURL(number) { openURL(url) }
                }
            } label: {
                actionLabel("Message", systemImage: "message.fill")
            }
            .buttonStyle(.glass)
        } else {
            actionButton("Message", systemImage: "message.fill", url: number.flatMap { Messaging.smsURL($0) })
        }
    }

    private func actionButton(_ title: LocalizedStringKey, systemImage: String, url: URL?) -> some View {
        Button { if let url { openURL(url) } } label: {
            actionLabel(title, systemImage: systemImage)
        }
        .buttonStyle(.glass)
        .disabled(url == nil)
    }

    private func actionLabel(_ title: LocalizedStringKey, systemImage: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage).font(.title3)
            Text(title).font(.caption.weight(.medium))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }

    private func countdownText(_ days: Int, entry: BirthdayEntry) -> String {
        switch days {
        case 0 where entry.kind == .anniversary: String(localized: "Anniversary today 💍")
        case 0 where entry.kind == .other: String(localized: "\(entry.occasion) is today ⭐️")
        case 0: String(localized: "Birthday today 🎉")
        case 1: String(localized: "Tomorrow")
        default: String(localized: "\(days) days to go")
        }
    }

    private func edit(_ entry: BirthdayEntry) {
        if let id = entry.manualId {
            editingManual = ManualStore.load().first { $0.id == id }
        } else if let cid = entry.contactId {
            editingContact = ContactID(id: cid)
        }
    }

    private func birthdayText(_ entry: BirthdayEntry) -> String {
        let md = BirthdayFormat.monthDay(entry)
        guard let year = entry.year else { return md }
        return "\(md), \(year)"
    }
}
