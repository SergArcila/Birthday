//
//  SearchView.swift
//  Birthday
//

import SwiftUI

struct SearchView: View {
    @Environment(BirthdayStore.self) private var store
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List(results) { entry in
                NavigationLink(value: entry.id) {
                    BirthdayRow(entry: entry, now: store.now)
                }
            }
            .overlay {
                if !query.isEmpty && results.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Search")
            .navigationDestination(for: String.self) { BirthdayDetailView(entryID: $0) }
        }
        .searchable(text: $query, prompt: "Names")
    }

    /// Everyone, A–Z, filtered by name (case and accent insensitive).
    private var results: [BirthdayEntry] {
        let q = query.trimmingCharacters(in: .whitespaces)
        return store.entries
            .filter { q.isEmpty || $0.fullName.range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            .sorted { $0.fullName.localizedStandardCompare($1.fullName) == .orderedAscending }
    }
}
