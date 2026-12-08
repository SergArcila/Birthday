//
//  ContentView.swift
//  Birthday
//
//  Upcoming tab: hero card with today's / the next birthdays, then sections.
//

import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(BirthdayStore.self) private var store
    @Environment(\.openURL) private var openURL
    @Environment(AppRouter.self) private var router

    @State private var showAddSheet = false
    @State private var editingManual: ManualBirthday?
    @State private var editingContact: ContactID?
    @State private var mode: Mode = .upcoming

    enum Mode: Hashable { case upcoming, passed }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.upcomingPath) {
            List {
                if store.contactsDenied {
                    contactsDeniedCard
                }

                if store.hasLoaded, !store.entries.isEmpty {
                    Picker("Show", selection: $mode) {
                        Text("Upcoming").tag(Mode.upcoming)
                        Text("Passed").tag(Mode.passed)
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }

                if mode == .passed {
                    passedSections
                } else {
                    upcomingSections
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(.compact)
            .overlay { emptyState }
            .navigationTitle("Birthdays")
            .navigationSubtitle(subtitle)
            .navigationDestination(for: String.self) { id in
                switch id {
                case AppRouter.missingBirthdaysRoute: MissingBirthdaysView()
                case AppRouter.hiddenRoute: HiddenPeopleView()
                default: BirthdayDetailView(entryID: id)
                }
            }
            .refreshable { await store.reload() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddSheet = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add birthday")
                }
            }
        }
        .sheet(isPresented: $showAddSheet, onDismiss: reload) { AddBirthdaySheet() }
        .sheet(item: $editingManual) { EditManualBirthdayView(item: $0) }
        .sheet(item: $editingContact, onDismiss: reload) { ContactBirthdayEditorView(contactId: $0.id) }
    }

    // MARK: - Passed

    private var passedGroups: [PassedSection] { PassedSection.group(store.entries, now: store.now) }

    @ViewBuilder
    private var passedSections: some View {
        ForEach(passedGroups) { section in
            Section {
                ForEach(section.items) { item in
                    NavigationLink(value: item.entry.id) {
                        PassedRow(entry: item.entry, daysAgo: item.daysAgo, now: store.now)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        trailingActions(for: item.entry)
                    }
                }
            } header: {
                Text(section.title)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                    .textCase(nil)
            }
        }
    }

    // MARK: - Upcoming

    @ViewBuilder
    private var upcomingSections: some View {
                if let hero = heroGroup {
                    HeroCard(entries: hero.entries, days: hero.days, now: store.now)
                        .overlay {
                            if hero.entries.count == 1 {
                                NavigationLink(value: hero.entries[0].id) { EmptyView() }.opacity(0)
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                ForEach(BirthdaySection.group(store.entries, now: store.now)) { section in
                    Section {
                        ForEach(section.entries) { entry in
                            NavigationLink(value: entry.id) {
                                BirthdayRow(entry: entry, now: store.now)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                trailingActions(for: entry)
                            }
                            .swipeActions(edge: .leading) {
                                if let number = entry.phoneNumbers.first, let url = Messaging.smsURL(number) {
                                    Button { openURL(url) } label: { Label("Message", systemImage: "message.fill") }
                                        .tint(.green)
                                }
                            }
                        }
                    } header: {
                        Text(section.kind.title)
                            .font(.title3.bold())
                            .foregroundStyle(.primary)
                            .textCase(nil)
                    }
                }

                if store.hasLoaded, !store.missingBirthdays.isEmpty || !store.hiddenEntries.isEmpty {
                    Section {
                        if !store.missingBirthdays.isEmpty {
                            missingRow
                        }
                        if !store.hiddenEntries.isEmpty {
                            hiddenRow
                        }
                    }
                }
    }

    // MARK: - Pieces

    private var missingRow: some View {
                        NavigationLink(value: AppRouter.missingBirthdaysRoute) {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Missing birthdays")
                                    Text("\(store.missingBirthdays.count) contacts without a birthday")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            } icon: {
                                Image(systemName: "person.crop.circle.badge.questionmark")
                            }
                        }
    }

    private var hiddenRow: some View {
        NavigationLink(value: AppRouter.hiddenRoute) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hidden")
                    Text("\(store.hiddenEntries.count) people with no reminders")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "eye.slash")
            }
        }
    }

    private func reload() { Task { await store.reload() } }

    /// Everyone celebrating on the soonest upcoming day.
    private var heroGroup: (entries: [BirthdayEntry], days: Int)? {
        let withDays = store.entries.map { ($0, $0.daysUntilNext(from: store.now)) }
        guard let soonest = withDays.map(\.1).min() else { return nil }
        let people = withDays.filter { $0.1 == soonest }.map(\.0)
            .sorted { $0.fullName.localizedStandardCompare($1.fullName) == .orderedAscending }
        return (people, soonest)
    }

    private var subtitle: String {
        guard store.hasLoaded, !store.entries.isEmpty else { return "" }
        if mode == .passed {
            let n = passedGroups.reduce(0) { $0 + $1.items.count }
            return String(localized: "\(n) so far this year")
        }
        let soon = store.entries.filter { $0.daysUntilNext(from: store.now) <= 30 }.count
        return soon == 0
            ? String(localized: "\(store.entries.count) people")
            : String(localized: "\(soon) in the next 30 days")
    }

    @ViewBuilder
    private var emptyState: some View {
        if !store.hasLoaded {
            ProgressView()
        } else if store.allEntries.isEmpty {
            ContentUnavailableView {
                Label("No birthdays yet", systemImage: "gift")
            } description: {
                Text("Add birthdays in Contacts, or add one here.")
            } actions: {
                Button("Add Birthday") { showAddSheet = true }
                    .buttonStyle(.glassProminent)
            }
        } else if mode == .passed, passedGroups.isEmpty {
            ContentUnavailableView("None yet this year", systemImage: "calendar.badge.checkmark",
                                   description: Text("Birthdays that already happened this year show up here."))
        }
    }

    private var contactsDeniedCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Contacts access is off", systemImage: "person.crop.circle.badge.exclamationmark")
                .font(.headline)
            Text("Allow access to see birthdays from your Contacts. Birthdays you add in the app still work.")
                .font(.footnote).foregroundStyle(.secondary)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.glass)
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private func trailingActions(for entry: BirthdayEntry) -> some View {
        Button { Task { await store.setHidden(true, for: entry) } } label: {
            Label("Hide", systemImage: "eye.slash")
        }
        .tint(.gray)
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

// MARK: - Row

struct BirthdayRow: View {
    let entry: BirthdayEntry
    let now: Date
    @Environment(BirthdayStore.self) private var store

    var body: some View {
        let days = entry.daysUntilNext(from: now)
        HStack(spacing: 14) {
            AvatarView(entry: entry, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                // Small icons sit next to the name so the date line has room for "Turns 60".
                HStack(spacing: 5) {
                    Text(entry.fullName)
                        .font(.body.weight(.semibold))
                        .lineLimit(1)
                    Group {
                        if entry.kind != .birthday {
                            Image(systemName: entry.kind.symbol)
                                .foregroundStyle(.tint)
                                .accessibilityLabel(entry.occasion)
                        }
                        if entry.isManual {
                            Image(systemName: "iphone")
                                .accessibilityLabel("Added in app")
                        }
                        if store.isHidden(entry) {
                            Image(systemName: "eye.slash")
                                .accessibilityLabel("Hidden")
                        }
                        if !store.note(for: entry).isEmpty {
                            Image(systemName: "gift")
                                .accessibilityLabel("Has notes")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                Text(verbatim: subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            CountdownBadge(days: days)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    /// One string, so it truncates once at the end instead of squeezing each piece.
    private var subtitle: String {
        let date = BirthdayFormat.nextDay(entry, now: now)
        let occasion = entry.kind == .other ? " · " + entry.occasion : ""
        guard let age = entry.ageTurning(from: now) else { return date + occasion }
        return date + occasion + " · " + entry.kind.yearsText(age)
    }
}

#Preview {
    ContentView().environment(BirthdayStore()).environment(AppRouter.shared).environment(Purchases.shared)
}
