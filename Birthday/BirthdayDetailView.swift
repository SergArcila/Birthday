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
                VStack(spacing: 8) {
                    Text(initials(entry))
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                        .frame(width: 88, height: 88)
                        .background(Circle().fill(LinearGradient(colors: [.pink, .orange],
                                                                 startPoint: .topLeading, endPoint: .bottomTrailing)))
                    Text(entry.fullName).font(.title2.bold()).multilineTextAlignment(.center)
                    Text(BirthdayFormat.countdown(days))
                        .font(.headline)
                        .foregroundStyle(days == 0 ? .pink : .secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section {
                LabeledContent("Birthday", value: birthdayText(entry))
                if let age = entry.ageTurning(from: store.now) {
                    LabeledContent(days == 0 ? "Turns today" : "Turns", value: "\(age)")
                }
                LabeledContent("Source", value: entry.isManual ? String(localized: "Added in app") : String(localized: "Contacts"))
            }

            Section {
                messageButton(entry)
            } footer: {
                if entry.phoneNumbers.isEmpty {
                    Text("Add a phone number to this person in Contacts to message them from here.")
                }
            }
        }
        .navigationTitle(entry.firstName.isEmpty ? entry.fullName : entry.firstName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    if let id = entry.manualId {
                        editingManual = ManualStore.load().first { $0.id == id }
                    } else if let cid = entry.contactId {
                        editingContact = ContactID(id: cid)
                    }
                }
            }
        }
        .sheet(item: $editingManual) { EditManualBirthdayView(item: $0) }
        .sheet(item: $editingContact, onDismiss: { Task { await store.reload() } }) {
            ContactBirthdayEditorView(contactId: $0.id)
        }
    }

    @ViewBuilder
    private func messageButton(_ entry: BirthdayEntry) -> some View {
        let label = Label("Message", systemImage: "message.fill")
        if entry.phoneNumbers.count > 1 {
            Menu {
                ForEach(entry.phoneNumbers, id: \.self) { number in
                    Button(number) { openMessages(number) }
                }
            } label: { label }
        } else {
            Button { entry.phoneNumbers.first.map(openMessages) } label: { label }
                .disabled(entry.phoneNumbers.isEmpty)
        }
    }

    private func openMessages(_ number: String) {
        let allowed = Set("+0123456789")
        let digits = number.filter { allowed.contains($0) }
        guard !digits.isEmpty, let url = URL(string: "sms:\(digits)") else { return }
        openURL(url)
    }

    private func birthdayText(_ entry: BirthdayEntry) -> String {
        let md = BirthdayFormat.monthDay(entry)
        guard let year = entry.year else { return md }
        return "\(md), \(year)"
    }

    private func initials(_ entry: BirthdayEntry) -> String {
        let letters = [entry.firstName, entry.lastName].compactMap(\.first).map(String.init)
        return letters.isEmpty ? "🎂" : letters.joined().uppercased()
    }
}
