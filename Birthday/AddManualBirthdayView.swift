//
//  AddManualBirthdayView.swift
//  Birthday
//
//  Adds a birthday that lives only in this app (not in Contacts).
//  Embedded in AddBirthdaySheet, which provides the navigation bar.
//

import SwiftUI

struct AddManualBirthdayView: View {
    @Environment(\.dismiss) private var dismiss
    var onSaved: (() -> Void)?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var month = Calendar.current.component(.month, from: Date())
    @State private var day = Calendar.current.component(.day, from: Date())
    @State private var year: Int?
    @State private var phone = ""

    var body: some View {
        Form {
            Section("Name") {
                TextField("First name", text: $firstName)
                    .textContentType(.givenName)
                TextField("Last name", text: $lastName)
                    .textContentType(.familyName)
                TextField("Phone (optional)", text: $phone)
                    .textContentType(.telephoneNumber)
                    .keyboardType(.phonePad)
            }
            Section {
                BirthdayDateFields(month: $month, day: $day, year: $year)
            } header: {
                Text("Birthday")
            } footer: {
                Text("Saved only in this app, not in your Contacts.")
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
        ManualStore.add(ManualBirthday(firstName: firstName, lastName: lastName,
                                       month: month, day: day, year: year, phone: phone))
        onSaved?()
        dismiss()
    }
}
