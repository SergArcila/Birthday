//
//  BirthdayDetailView.swift
//  Birthday
//

import SwiftUI

struct BirthdayDetailView: View {
    let entryID: String

    @Environment(BirthdayStore.self) private var store
    @Environment(\.openURL) private var openURL
    @State private var editingManual: ManualBirthday?
    @State private var editingContact: ContactID?
    @State private var noteDraft = ""
    @FocusState private var noteFocused: Bool

    var body: some View {
        if let entry = store.entries.first(where: { $0.id == entryID }) {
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

            Section {
                LabeledContent("Birthday", value: birthdayText(entry))
                if let next = entry.nextOccurrence(from: store.now) {
                    LabeledContent("Next", value: BirthdayFormat.longDay(next))
                }
                if let age = entry.ageTurning(from: store.now) {
                    LabeledContent(days == 0 ? "Turns today" : "Turns", value: "\(age)")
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

    private func header(_ entry: BirthdayEntry, days: Int) -> some View {
        VStack(spacing: 14) {
            AvatarView(entry: entry, size: 112)
            VStack(spacing: 4) {
                Text(entry.fullName)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                Text(countdownText(days))
                    .font(.headline)
                    .foregroundStyle(days == 0 ? Color.accentColor : .secondary)
            }

            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    actionButton("Message", systemImage: "message.fill",
                                 url: entry.phoneNumbers.first.flatMap(Messaging.smsURL))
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
                     ? LocalizedStringKey("Saved in this app only, so there's no phone number to message or call.")
                     : "Add a phone number in Contacts to message or call from here.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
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

    private func countdownText(_ days: Int) -> String {
        switch days {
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
