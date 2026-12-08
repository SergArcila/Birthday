//
//  EditManualBirthdayView.swift
//  Birthday
//

import SwiftUI

struct EditManualBirthdayView: View {
    @Environment(\.dismiss) private var dismiss

    let item: ManualBirthday
    var onSaved: (() -> Void)?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var month = 1
    @State private var day = 1
    @State private var year: Int?
    @State private var phone = ""
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("First name", text: $firstName)
                    TextField("Last name", text: $lastName)
                    TextField("Phone (optional)", text: $phone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                }
                Section("Birthday") {
                    BirthdayDateFields(month: $month, day: $day, year: $year)
                }
                Section {
                    Button("Delete Birthday", role: .destructive) { confirmDelete = true }
                }
            }
            .clampingDay(month: month, day: $day, year: year)
            .navigationTitle("Edit Birthday")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark") { save() }
                        .disabled(firstName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("Delete this birthday?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    ManualStore.remove(id: item.id)
                    onSaved?()
                    dismiss()
                }
            }
            .onAppear {
                firstName = item.firstName
                lastName = item.lastName
                month = item.month
                day = item.day
                year = BirthdayMath.sanitizedYear(item.year)
                phone = item.phone ?? ""
            }
        }
    }

    private func save() {
        ManualStore.update(ManualBirthday(id: item.id, firstName: firstName, lastName: lastName,
                                          month: month, day: day, year: year, phone: phone))
        onSaved?()
        dismiss()
    }
}
