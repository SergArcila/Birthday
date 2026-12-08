//
//  RootView.swift
//  Birthday
//
//  iOS 26+ tab layout: Upcoming, Calendar, Settings, and a dedicated Search tab
//  (rendered as the floating Liquid Glass search button).
//

import SwiftUI

struct RootView: View {
    enum AppTab: Hashable { case upcoming, calendar, settings, search }

    @State private var selection: AppTab = .upcoming

    var body: some View {
        TabView(selection: $selection) {
            Tab("Upcoming", systemImage: "gift", value: AppTab.upcoming) {
                ContentView()
            }
            Tab("Calendar", systemImage: "calendar", value: AppTab.calendar) {
                BirthdaysCalendarScreen()
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsView()
            }
            Tab(value: AppTab.search, role: .search) {
                SearchView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

#Preview {
    RootView().environment(BirthdayStore())
}
