//
//  AddBirthdaySheet.swift
//  Birthday
//
//  Created by Sergio Arcila on 8/19/25.
//

import SwiftUI

struct AddBirthdaySheet: View {
    enum Mode: String, CaseIterable, Identifiable {
        case contacts, newContact, manual
        var id: Self { self }
        var title: LocalizedStringKey {
            switch self {
            case .contacts: "Contacts"
            case .newContact: "New Contact"
            case .manual: "In App Only"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    var onSaved: (() -> Void)?

    @State private var mode: Mode = .contacts
    @State private var searchText = ""
    @State private var results: [ContactLite] = []
    @State private var isSearching = false
    @State private var editing: ContactID?

    var body: some View {
        NavigationStack {
            Group {
                switch mode {
                case .contacts: contactsPane
                case .newContact: NewContactView { onSaved?(); dismiss() }
                case .manual: AddManualBirthdayView { onSaved?(); dismiss() }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                Picker("Add from", selection: $mode) {
                    ForEach(Mode.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .navigationTitle("Add Birthday")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark", role: .close) { dismiss() }
                }
            }
            .sheet(item: $editing) { id in
                ContactBirthdayEditorView(contactId: id.id) { onSaved?() }
            }
        }
    }

    // MARK: - Contacts mode

    private var contactsPane: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search contacts", text: $searchText)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.words)
                    if isSearching { ProgressView() }
                }
            } footer: {
                if searchText.isEmpty {
                    Text("Find someone in your Contacts to add or change their birthday.")
                }
            }

            if !results.isEmpty {
                Section {
                    ForEach(results) { contact in
                        Button { editing = ContactID(id: contact.id) } label: {
                            contactRow(contact)
                        }
                        .tint(.primary)
                    }
                }
            } else if searchText.trimmingCharacters(in: .whitespaces).count >= 2 && !isSearching {
                ContentUnavailableView("No matches",
                                       systemImage: "person.crop.circle.badge.questionmark",
                                       description: Text("Try a different name."))
            }
        }
        .task(id: searchText) {
            try? await Task.sleep(for: .milliseconds(250))   // debounce while typing
            guard !Task.isCancelled else { return }
            await runSearch()
        }
    }

    private func contactRow(_ c: ContactLite) -> some View {
        let entry = BirthdayEntry(source: .contact(id: c.id), firstName: c.givenName, lastName: c.familyName,
                                  month: c.month ?? 1, day: c.day ?? 1, year: c.year)
        return HStack(spacing: 12) {
            AvatarView(entry: entry, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.fullName).font(.body.weight(.semibold))
                Text(c.month == nil ? String(localized: "No birthday yet") : BirthdayFormat.monthDay(entry))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: c.month == nil ? "plus.circle.fill" : "pencil.circle.fill")
                .font(.title2)
                .foregroundStyle(Color.accentColor)
        }
    }

    @MainActor
    private func runSearch() async {
        let q = searchText.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { results = []; return }
        isSearching = true
        defer { isSearching = false }
        results = (try? await ContactsProvider.searchContacts(matching: q)) ?? []
    }
}
