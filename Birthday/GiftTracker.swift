//
//  GiftTracker.swift
//  Birthday
//
//  Birthday Pro: a gift list per person: ideas, what you bought, and what you gave each year.
//  Stored on the device in the App Group, keyed by BirthdayEntry.id.
//

import SwiftUI

struct GiftItem: Identifiable, Codable, Hashable, Sendable {
    enum Status: String, Codable, CaseIterable, Sendable {
        case idea, bought, given

        var label: LocalizedStringResource {
            switch self {
            case .idea: "Idea"
            case .bought: "Bought"
            case .given: "Given"
            }
        }

        var icon: String {
            switch self {
            case .idea: "lightbulb"
            case .bought: "bag.fill"
            case .given: "gift.fill"
            }
        }
    }

    var id = UUID()
    var title: String
    var status: Status = .idea
    /// The year it was bought or given (set automatically when its status changes).
    var year: Int?
    var price: Double?
}

enum GiftStore {
    static let key = "gifts_v1"

    static func load(defaults: UserDefaults = AppGroup.defaults) -> [String: [GiftItem]] {
        guard let data = defaults.data(forKey: key) else { return [:] }
        return (try? JSONDecoder().decode([String: [GiftItem]].self, from: data)) ?? [:]
    }

    static func save(_ all: [String: [GiftItem]], defaults: UserDefaults = AppGroup.defaults) {
        let cleaned = all.filter { !$0.value.isEmpty }
        defaults.set(try? JSONEncoder().encode(cleaned), forKey: key)
    }

    @discardableResult
    static func set(_ gifts: [GiftItem], for entryID: String,
                    defaults: UserDefaults = AppGroup.defaults) -> [String: [GiftItem]] {
        var all = load(defaults: defaults)
        all[entryID] = gifts.isEmpty ? nil : gifts
        save(all, defaults: defaults)
        return all
    }

    static func remove(entryID: String, defaults: UserDefaults = AppGroup.defaults) {
        set([], for: entryID, defaults: defaults)
    }

    /// Ideas first, then bought, then given (newest year first).
    static func sorted(_ gifts: [GiftItem]) -> [GiftItem] {
        let order: [GiftItem.Status: Int] = [.idea: 0, .bought: 1, .given: 2]
        return gifts.enumerated().sorted { a, b in
            let (x, y) = (a.element, b.element)
            if x.status != y.status { return order[x.status]! < order[y.status]! }
            if x.status == .given, x.year != y.year { return (x.year ?? 0) > (y.year ?? 0) }
            return a.offset < b.offset
        }.map(\.element)
    }

    /// Money spent on gifts that were bought or given in `year`.
    static func spent(_ gifts: [GiftItem], year: Int) -> Double {
        gifts.filter { $0.status != .idea && $0.year == year }.compactMap(\.price).reduce(0, +)
    }
}

// MARK: - Detail page section

struct GiftTrackerSection: View {
    let entry: BirthdayEntry
    @Environment(BirthdayStore.self) private var store
    @State private var newTitle = ""
    @State private var editing: GiftItem?
    @FocusState private var adding: Bool

    var body: some View {
        let gifts = GiftStore.sorted(store.gifts(for: entry))
        Section {
            ForEach(gifts) { gift in
                Button { editing = gift } label: { row(gift) }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .leading) {
                        if gift.status != .given {
                            Button {
                                update(gift) { $0.status = $0.status == .idea ? .bought : .given }
                            } label: {
                                Label(gift.status == .idea ? "Bought" : "Given",
                                      systemImage: gift.status == .idea ? "bag.fill" : "gift.fill")
                            }
                            .tint(.green)
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            store.setGifts(store.gifts(for: entry).filter { $0.id != gift.id }, for: entry)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
            HStack {
                Image(systemName: "plus.circle.fill").foregroundStyle(.tint)
                TextField("Add a gift idea", text: $newTitle)
                    .focused($adding)
                    .submitLabel(.done)
                    .onSubmit(add)
            }
        } header: {
            Label("Gift Tracker", systemImage: "checklist")
        } footer: {
            footer(gifts)
        }
        .sheet(item: $editing) { gift in
            GiftEditor(gift: gift) { updated in
                var all = store.gifts(for: entry)
                if let updated {
                    if let i = all.firstIndex(where: { $0.id == updated.id }) { all[i] = updated }
                } else {
                    all.removeAll { $0.id == gift.id }
                }
                store.setGifts(all, for: entry)
            }
        }
    }

    private func row(_ gift: GiftItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: gift.status.icon)
                .foregroundStyle(gift.status == .idea ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(gift.title)
                    .foregroundStyle(.primary)
                    .strikethrough(gift.status == .given, color: .secondary)
                if let detail = detail(gift) {
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .contentShape(.rect)
    }

    private func detail(_ gift: GiftItem) -> String? {
        var parts: [String] = []
        switch gift.status {
        case .idea: break
        case .bought: parts.append(String(localized: "Bought"))
        case .given: parts.append(gift.year.map { String(localized: "Given in \(String($0))") } ?? String(localized: "Given"))
        }
        if let price = gift.price {
            parts.append(price.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD")))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func footer(_ gifts: [GiftItem]) -> some View {
        let year = Calendar.current.component(.year, from: store.now)
        let spent = GiftStore.spent(gifts, year: year)
        if spent > 0 {
            Text("Spent this year: \(spent.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD")))")
        } else {
            Text("Swipe right to mark a gift as bought or given. Tap one to add a price.")
        }
    }

    private func add() {
        let title = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        store.setGifts(store.gifts(for: entry) + [GiftItem(title: title)], for: entry)
        newTitle = ""
        adding = true
    }

    private func update(_ gift: GiftItem, _ change: (inout GiftItem) -> Void) {
        var all = store.gifts(for: entry)
        guard let i = all.firstIndex(where: { $0.id == gift.id }) else { return }
        let before = all[i].status
        change(&all[i])
        if all[i].status != before, all[i].status != .idea {
            all[i].year = Calendar.current.component(.year, from: store.now)   // bought or given this year
        }
        store.setGifts(all, for: entry)
    }
}

// MARK: - Editor

struct GiftEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var gift: GiftItem
    /// nil = deleted.
    let onDone: (GiftItem?) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Gift", text: $gift.title)
                Picker("Status", selection: $gift.status) {
                    ForEach(GiftItem.Status.allCases, id: \.self) { status in
                        Label { Text(status.label) } icon: { Image(systemName: status.icon) }.tag(status)
                    }
                }
                .pickerStyle(.segmented)
                TextField("Price", value: $gift.price,
                          format: .currency(code: Locale.current.currency?.identifier ?? "USD"))
                    .keyboardType(.decimalPad)
                if gift.status == .given {
                    Picker("Year", selection: Binding(
                        get: { gift.year ?? Calendar.current.component(.year, from: Date()) },
                        set: { gift.year = $0 })) {
                        let now = Calendar.current.component(.year, from: Date())
                        ForEach((now - 30...now).reversed(), id: \.self) { Text(String($0)).tag($0) }
                    }
                }
                Section {
                    Button("Delete Gift", role: .destructive) {
                        onDone(nil)
                        dismiss()
                    }
                }
            }
            .navigationTitle("Gift")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark") {
                        if gift.status != .idea, gift.year == nil {
                            gift.year = Calendar.current.component(.year, from: Date())
                        }
                        onDone(gift)
                        dismiss()
                    }
                    .disabled(gift.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
