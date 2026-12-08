//
//  SearchView.swift
//  Birthday
//

import SwiftUI

struct SearchView: View {
    @Environment(BirthdayStore.self) private var store
    @State private var query = ""
    @FocusState private var searchFocused: Bool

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
            // Always visible (not hidden until you pull down), and ready to type on arrival.
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Names or notes")
            .searchFocused($searchFocused)
            .onAppear { if query.isEmpty { searchFocused = true } }
        }
    }

    /// Everyone, A–Z, filtered by name or notes (case and accent insensitive),
    /// so searching "roses" finds whoever you noted loves roses.
    private var results: [BirthdayEntry] {
        let q = query.trimmingCharacters(in: .whitespaces)
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return store.allEntries
            .filter {
                q.isEmpty
                    || $0.fullName.range(of: q, options: options) != nil
                    || store.note(for: $0).range(of: q, options: options) != nil
            }
            .sorted { $0.fullName.localizedStandardCompare($1.fullName) == .orderedAscending }
    }
}
