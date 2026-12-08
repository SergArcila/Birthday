//
//  NewContactView.swift
//  Birthday
//
//  Creates a new contact (with birthday) in the iPhone's Contacts.
//  Embedded in AddBirthdaySheet, which provides the navigation bar.
//

import SwiftUI

struct NewContactView: View {
    @Environment(\.dismiss) private var dismiss
    var onSaved: (() -> Void)?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var phone = ""
    @State private var month = Calendar.current.component(.month, from: Date())
    @State private var day = Calendar.current.component(.day, from: Date())
    @State private var year: Int?
    @State private var errorText: String?

    var body: some View {
        Form {
            Section("Name") {
                TextField("First name", text: $firstName)
                    .textContentType(.givenName)
                TextField("Last name", text: $lastName)
                    .textContentType(.familyName)
            }
            Section("Phone (optional)") {
                TextField("Mobile number", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
            }
            Section {
                BirthdayDateFields(month: $month, day: $day, year: $year)
            } header: {
                Text("Birthday")
            } footer: {
                Text("Creates a new contact in your iPhone’s Contacts.")
            }
            if let errorText {
                Section { Text(errorText).foregroundStyle(.red).font(.footnote) }
            }
        }
        .clampingDay(month: month, day: $day, year: year)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", systemImage: "checkmark") { save() }
                    .disabled(firstName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func save() {
        do {
            try ContactsProvider.createContact(
                firstName: firstName, lastName: lastName,
                phone: phone.isEmpty ? nil : phone,
                month: month, day: day, year: year
            )
            onSaved?()
            dismiss()
        } catch {
            errorText = String(localized: "Could not create the contact.")
        }
    }
}
