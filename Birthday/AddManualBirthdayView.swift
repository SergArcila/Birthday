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
    @Environment(Purchases.self) private var purchases
    var onSaved: (() -> Void)?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var month = Calendar.current.component(.month, from: Date())
    @State private var day = Calendar.current.component(.day, from: Date())
    @State private var year: Int?
    @State private var phone = ""
    @State private var kind: EventKind = .birthday
    @State private var label = ""

    var body: some View {
        Form {
            Section {
                if purchases.isPro {
                    Picker("Type", selection: $kind) {
                        ForEach(EventKind.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    if kind == .other {
                        TextField("What is it? (e.g. Adoption day)", text: $label)
                    }
                } else {
                    ProTeaserRow(title: "Anniversaries & more",
                                 detail: "Add anniversaries and other yearly dates.",
                                 icon: "heart")
                }
            } footer: {
                if kind == .anniversary {
                    Text("Use both names, for example “Mom & Dad”.")
                }
            }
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
                Text(kind == .birthday ? "Birthday" : "Date")
            } footer: {
                Text("Saved only in this app, not in your Contacts.")
            }
        }
        .clampingDay(month: month, day: $day, year: year)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", systemImage: "checkmark") { save() }
                    .disabled(!canSave)
            }
        }
    }

    private var canSave: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty
            && (kind != .other || !label.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    private func save() {
        ManualStore.add(ManualBirthday(firstName: firstName, lastName: lastName,
                                       month: month, day: day, year: year, phone: phone,
                                       kind: kind, label: label))
        onSaved?()
        dismiss()
    }
}
