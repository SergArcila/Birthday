//
//  ContentView.swift
//  Birthday
//
//  Created by Sergio Arcila on 8/19/25.
//

import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(BirthdayStore.self) private var store
    @Environment(\.openURL) private var openURL

    @State private var searchText = ""
    @State private var showAddSheet = false
    @State private var showSettings = false
    @State private var editingManual: ManualBirthday?
    @State private var editingContact: ContactID?

    var body: some View {
        NavigationStack {
            List {
                if store.contactsDenied {
                    contactsDeniedRow
                }

                if store.entries.isEmpty {
                    if store.hasLoaded {
                        ContentUnavailableView(
                            "No birthdays yet",
                            systemImage: "gift",
                            description: Text("Add birthdays in Contacts or tap + to add one.")
                        )
                    }
                } else if !searchText.isEmpty && filtered.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    let sections = BirthdaySection.group(filtered, now: store.now)
                    if searchText.isEmpty {
                        todayHeader(count: sections.first { $0.kind == .today }?.entries.count ?? 0)
                    }
                    ForEach(sections) { section in
                        Section(section.kind.title) {
                            ForEach(section.entries) { entry in
                                NavigationLink(value: entry.id) {
                                    BirthdayRow(entry: entry, now: store.now)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    swipeActions(for: entry)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Birthdays")
            .navigationDestination(for: String.self) { id in
                BirthdayDetailView(entryID: id)
            }
            .searchable(text: $searchText, prompt: "Search names")
            .refreshable { await store.reload() }
            .overlay {
                if !store.hasLoaded { ProgressView() }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showAddSheet = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add birthday")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink {
                        BirthdaysCalendarScreen(entries: store.entries)
                    } label: { Image(systemName: "calendar") }
                        .accessibilityLabel("Calendar")
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showAddSheet, onDismiss: reload) { AddBirthdaySheet() }
        .sheet(item: $editingManual) { EditManualBirthdayView(item: $0) }
        .sheet(item: $editingContact, onDismiss: reload) { ContactBirthdayEditorView(contactId: $0.id) }
    }

    private func reload() { Task { await store.reload() } }

    private var filtered: [BirthdayEntry] {
        let q = searchText.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return store.entries }
        return store.entries.filter {
            $0.fullName.range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    // MARK: - Pieces

    @ViewBuilder
    private func todayHeader(count: Int) -> some View {
        if count > 0 {
            TodayBanner(count: count)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        }
    }

    private var contactsDeniedRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Contacts access is off", systemImage: "person.crop.circle.badge.exclamationmark")
                .font(.headline)
            Text("Allow access to show birthdays from your Contacts. Manual entries still work.")
                .font(.footnote).foregroundStyle(.secondary)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .font(.footnote.bold())
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func swipeActions(for entry: BirthdayEntry) -> some View {
        if let manualId = entry.manualId {
            Button(role: .destructive) { ManualStore.remove(id: manualId) } label: {
                Label("Delete", systemImage: "trash")
            }
            Button {
                editingManual = ManualStore.load().first { $0.id == manualId }
            } label: { Label("Edit", systemImage: "pencil") }
        } else if let cid = entry.contactId {
            Button { editingContact = ContactID(id: cid) } label: {
                Label("Edit", systemImage: "pencil")
            }
        }
    }
}

struct ContactID: Identifiable { let id: String }

// MARK: - Sections

struct BirthdaySection: Identifiable {
    enum Kind: Int, CaseIterable {
        case today, thisWeek, thisMonth, later

        var title: LocalizedStringKey {
            switch self {
            case .today: "Today"
            case .thisWeek: "This week"
            case .thisMonth: "This month"
            case .later: "Later"
            }
        }

        /// today = 0 days, this week = 1–7, this month = 8–30, later = 31+.
        init(daysUntil d: Int) {
            switch d {
            case 0: self = .today
            case 1...7: self = .thisWeek
            case 8...30: self = .thisMonth
            default: self = .later
            }
        }
    }

    let kind: Kind
    let entries: [BirthdayEntry]
    var id: Int { kind.rawValue }

    static func group(_ entries: [BirthdayEntry], now: Date, calendar: Calendar = .current) -> [BirthdaySection] {
        let withDays: [(BirthdayEntry, Int)] = entries
            .map { ($0, $0.daysUntilNext(from: now, calendar: calendar)) }
            .sorted { (a: (BirthdayEntry, Int), b: (BirthdayEntry, Int)) -> Bool in
                if a.1 != b.1 { return a.1 < b.1 }
                return a.0.fullName.localizedStandardCompare(b.0.fullName) == .orderedAscending
            }
        let grouped = Dictionary(grouping: withDays) { Kind(daysUntil: $0.1) }
        return Kind.allCases.compactMap { kind in
            guard let items = grouped[kind], !items.isEmpty else { return nil }
            return BirthdaySection(kind: kind, entries: items.map(\.0))
        }
    }
}

// MARK: - Formatting helpers

enum BirthdayFormat {
    /// "Today", "Tomorrow", "in 5 days".
    static func countdown(_ days: Int) -> String {
        switch days {
        case 0: String(localized: "Today")
        case 1: String(localized: "Tomorrow")
        default: String(localized: "in \(days) days")
        }
    }

    /// "Mar 14" — the birthday itself (Feb 29 stays Feb 29).
    static func monthDay(_ entry: BirthdayEntry) -> String {
        var comps = DateComponents(year: 2000, month: entry.month, day: entry.day)
        comps.calendar = Calendar(identifier: .gregorian)
        guard let date = comps.date else { return "\(entry.month)/\(entry.day)" }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}

// MARK: - Row & banner

struct BirthdayRow: View {
    let entry: BirthdayEntry
    let now: Date

    var body: some View {
        let days = entry.daysUntilNext(from: now)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.fullName).font(.headline)
                HStack(spacing: 4) {
                    Text(BirthdayFormat.monthDay(entry))
                    if let age = entry.ageTurning(from: now) {
                        Text("· turns \(age)")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Text(BirthdayFormat.countdown(days))
                .font(.subheadline.weight(days <= 1 ? .semibold : .regular))
                .foregroundStyle(days == 0 ? Color.pink : days == 1 ? Color.orange : Color.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

struct TodayBanner: View {
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(count == 1 ? "1 birthday today 🎉" : "\(count) birthdays today 🎉")
                .font(.title3).bold()
            Text("Don’t forget to send a message!")
                .font(.footnote).opacity(0.95)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            LinearGradient(colors: [.pink.opacity(0.9), .orange.opacity(0.9)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.vertical, 4)
    }
}

#Preview {
    ContentView().environment(BirthdayStore())
}
