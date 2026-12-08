//
//  EditManualBirthdayView.swift
//  Birthday
//

import SwiftUI

struct EditManualBirthdayView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Purchases.self) private var purchases

    let item: ManualBirthday
    var onSaved: (() -> Void)?

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var month = 1
    @State private var day = 1
    @State private var year: Int?
    @State private var phone = ""
    @State private var kind: EventKind = .birthday
    @State private var label = ""
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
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
                    TextField("Last name", text: $lastName)
                    TextField("Phone (optional)", text: $phone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                }
                Section(kind == .birthday ? "Birthday" : "Date") {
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
                        .disabled(firstName.trimmingCharacters(in: .whitespaces).isEmpty
                                  || (kind == .other && label.trimmingCharacters(in: .whitespaces).isEmpty))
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
                kind = item.kind ?? .birthday
                label = item.label ?? ""
            }
        }
    }

    private func save() {
        ManualStore.update(ManualBirthday(id: item.id, firstName: firstName, lastName: lastName,
                                          month: month, day: day, year: year, phone: phone,
                                          kind: kind, label: label))
        onSaved?()
        dismiss()
    }
}
