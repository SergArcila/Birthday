//
//  ContentView.swift
//  Birthday
//
//  Created by Sergio Arcila on 8/19/25.
//

import SwiftUI
import Contacts
import UIKit

struct ContentView: View {
    private var currentYear: Int {
        Calendar.current.component(.year, from: Date())
    }

    private func nextOccurrenceYear(_ month: Int, _ day: Int) -> Int {
        let date = nextDate(month, day) // you already have nextDate(_:_:)
        return Calendar.current.component(.year, from: date)
    }

    /// Split the "coming up" group into this year vs. next year.
    private var upcomingSplit: (thisYear: [RowItem], nextYear: [RowItem]) {
        var thisYear: [RowItem] = []
        var nextYear: [RowItem] = []
        for item in groups.upcoming {
            if nextOccurrenceYear(item.month, item.day) == currentYear {
                thisYear.append(item)
            } else {
                nextYear.append(item)
            }
        }
        // keep your “soonest first” ordering
        let sorter: (RowItem, RowItem) -> Bool = { a, b in
            daysUntilNext(a.month, a.day) < daysUntilNext(b.month, b.day)
        }
        return (thisYear.sorted(by: sorter), nextYear.sorted(by: sorter))
    }

    private func yearHeader(_ year: Int) -> some View {
        Text(verbatim: String(year))
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.leading, 4)
    }

    private var noTodayRow: some View {
        Text("No birthdays today :(")
            .font(.callout)
            .foregroundStyle(.primary)
    }
    @Environment(BirthdayStore.self) private var store

    // UI
    @State private var showAddSheet = false
    @State private var showSettings = false
    @State private var editingManual: ManualBirthday?
    private struct ContactID: Identifiable { let id: String }
    @State private var editingContact: ContactID?

    var body: some View {
        NavigationStack {
            List {
                if allItems.isEmpty {
                    ContentUnavailableView(
                        "No birthdays yet",
                        systemImage: "gift",
                        description: Text("Add from Contacts or manually to get started.")
                    )
                }
                else {
                    // TODAY — big banner + rows
                    // TODAY — one section, consistent spacing with others
                    Section{
                        if !groups.today.isEmpty {
                            // 1) Banner (no header)
                            Section {
                                todayBanner(count: groups.today.count)
                                    .listRowInsets(.init(top: 0, leading: 0, bottom: 0, trailing: 16))
                                    .listRowBackground(Color.clear)
                            }
                        }
                    }
                    Section {
                        if groups.today.isEmpty {
                            noTodayRow            // now inside the section ✅
                            // (no custom insets here; let List handle it)
                        } else {
                            ForEach(groups.today) { row in
                                rowView(row)
                            }
                        }
                    } header: {
                        sectionHeader(title: "Today")
                    }
                    
                    // THIS WEEK (1–7 days) — separate section
                    if !groups.week.isEmpty {
                        Section {
                            ForEach(groups.week) { row in rowView(row) }
                        } header: {
                            sectionHeader(title: "This week")
                        }
                    }
                    
                    // COMING UP (8+ days), then next year
                    let split = upcomingSplit
                    if !split.thisYear.isEmpty {
                        Section {
                            ForEach(split.thisYear) { row in rowView(row) }
                        } header: {
                            sectionHeader(title: "Coming up")
                        }
                    }
                    if !split.nextYear.isEmpty {
                        Section {
                            ForEach(split.nextYear) { row in rowView(row) }
                        } header: {
                            yearHeader(currentYear + 1)
                        }
                    }
                }
            }
            .navigationTitle("Birthdays")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showAddSheet = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add birthday")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink {
                        // if you don't keep manual, pass []
                        BirthdaysCalendarScreen(entries: store.entries)
                    } label: { Image(systemName: "calendar") }

                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
            .refreshable { await reloadAll() }
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showAddSheet) {
            AddBirthdaySheet {
                Task { await reloadAll() }
            }
        }
        .sheet(item: $editingManual) { m in
            EditManualBirthdayView(item: m)
        }

        .sheet(item: $editingContact) { id in
            ContactBirthdayEditorView(contactId: id.id) {
                Task { await reloadAll() }
            }
        }
    }

    // MARK: - Row view

    @ViewBuilder
    private func rowView(_ item: RowItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.fullName).font(.headline)
                Text("\(formattedMonthDay(item.month, item.day)) · \(countdownString(item.month, item.day))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if item.isManual {
                Text("Manual")
                    .font(.caption2)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.gray.opacity(0.15))
                    .clipShape(Capsule())
            } else {
                Text("🎂")
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if let manualId = item.manualId,
               let m = ManualStore.load().first(where: { $0.id == manualId }) {

                Button {
                    editingManual = m
                } label: {
                    Label("Edit", systemImage: "pencil")
                }

                Button(role: .destructive) {
                    deleteManual(manualId)
                } label: {
                    Label("Delete", systemImage: "trash")
                }

            } else if let cid = item.contactId {
                Button {
                    editingContact = ContactID(id: cid)
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
            }
        }
    }

    // MARK: - Section headers & banner

    private func sectionHeader(title: String) -> some View {
        Text(title.uppercased())
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.leading, 4)
    }

    private func todayBanner(count: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("TODAY").font(.caption).bold().opacity(0.9)
            Text(count == 1 ? "You have 1 birthday 🎉" : "You have \(count) birthdays 🎉")
                .font(.title3).bold()
            Text("Don’t forget to send a message!")
                .font(.footnote).opacity(0.95)
        }
        .padding(16)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [Color.pink.opacity(0.9), Color.orange.opacity(0.9)]),
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        )
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 6)
        .padding(.vertical, 4)
    }

    // MARK: - Grouping

    typealias RowItem = BirthdayEntry

    private var allItems: [RowItem] { store.entries }

    private var groups: (today: [RowItem], week: [RowItem], upcoming: [RowItem]) {
        var today: [RowItem] = []
        var week: [RowItem] = []
        var upcoming: [RowItem] = []
        for item in allItems {
            let d = daysUntilNext(item.month, item.day)
            if d == 0 { today.append(item) }
            else if d <= 7 { week.append(item) }
            else { upcoming.append(item) }
        }
        // sort each by “soonest”
        let sorter: (RowItem, RowItem) -> Bool = { a, b in
            daysUntilNext(a.month, a.day) < daysUntilNext(b.month, b.day)
        }
        return (today.sorted(by: sorter), week.sorted(by: sorter), upcoming.sorted(by: sorter))
    }

    func reloadAll() async { await store.reload() }

    func deleteManual(_ id: UUID) { ManualStore.remove(id: id) }

    // MARK: - Date helpers

    func nextDate(_ month: Int, _ day: Int) -> Date {
        BirthdayMath.nextOccurrence(month: month, day: day, from: store.now, calendar: .current) ?? store.now
    }

    func daysUntilNext(_ month: Int, _ day: Int) -> Int {
        BirthdayMath.daysUntilNext(month: month, day: day, from: store.now, calendar: .current)
    }

    func countdownString(_ month: Int, _ day: Int) -> String {
        let d = daysUntilNext(month, day)
        if d == 0 { return "Today 🎉" }
        if d == 1 { return "in 1 day" }
        return "in \(d) days"
    }

    func formattedMonthDay(_ month: Int, _ day: Int) -> String {
        let date = Calendar.current.date(from: DateComponents(year: 2000, month: month, day: day))!
        let df = DateFormatter(); df.dateFormat = "MMM d"
        return df.string(from: date)
    }
}

#Preview {
    ContentView().environment(BirthdayStore())
}
