//
//  MissingBirthdaysView.swift
//  Birthday
//
//  Contacts that have no birthday yet, so you can fill them in quickly.
//  Saving writes the birthday to the contact in Contacts.
//

import SwiftUI

struct MissingBirthdaysView: View {
    @Environment(BirthdayStore.self) private var store
    @State private var query = ""
    @State private var editing: ContactID?

    var body: some View {
        List {
            Section {
                ForEach(results) { contact in
                    Button { editing = ContactID(id: contact.id) } label: {
                        HStack(spacing: 14) {
                            AvatarView(name: contact.name, initials: contact.initials,
                                       imageData: contact.imageData, size: 40)
                            Text(contact.name)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(.tint)
                                .imageScale(.large)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Add birthday for \(contact.name)")
                }
            } footer: {
                if !store.missingBirthdays.isEmpty {
                    Text("Birthdays you add here are saved to the contact in Contacts.")
                }
            }
        }
        .overlay {
            if store.missingBirthdays.isEmpty {
                ContentUnavailableView("Everyone has a birthday", systemImage: "checkmark.seal",
                                       description: Text("All your contacts have a birthday saved."))
            } else if results.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
        .navigationTitle("Missing Birthdays")
        .navigationSubtitle(String(localized: "\(store.missingBirthdays.count) contacts"))
        .searchable(text: $query, prompt: "Names")
        .sheet(item: $editing, onDismiss: { Task { await store.reload() } }) {
            ContactBirthdayEditorView(contactId: $0.id)
        }
    }

    private var results: [MissingBirthdayContact] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return store.missingBirthdays }
        return store.missingBirthdays.filter {
            $0.name.range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }
}
