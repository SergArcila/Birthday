//
//  HiddenPeopleView.swift
//  Birthday
//
//  Everyone you've hidden. Unhide brings back their reminders and puts them back in the lists.
//

import SwiftUI

struct HiddenPeopleView: View {
    @Environment(BirthdayStore.self) private var store

    var body: some View {
        List {
            Section {
                ForEach(store.hiddenEntries) { entry in
                    NavigationLink(value: entry.id) {
                        BirthdayRow(entry: entry, now: store.now)
                    }
                    .swipeActions(edge: .trailing) {
                        Button { Task { await store.setHidden(false, for: entry) } } label: {
                            Label("Unhide", systemImage: "eye")
                        }
                        .tint(.accentColor)
                    }
                }
            } footer: {
                if !store.hiddenEntries.isEmpty {
                    Text("Hidden people get no reminders and don't show up in Upcoming, Calendar or the widget. Swipe left to unhide.")
                }
            }
        }
        .overlay {
            if store.hiddenEntries.isEmpty {
                ContentUnavailableView("No one is hidden", systemImage: "eye",
                                       description: Text("Swipe left on someone in Upcoming and tap Hide."))
            }
        }
        .navigationTitle("Hidden")
        .navigationSubtitle(String(localized: "\(store.hiddenEntries.count) people"))
    }
}
