//
//  RootView.swift
//  Birthday
//
//  iOS 26+ tab layout: Upcoming, Calendar, Settings, and a dedicated Search tab
//  (rendered as the floating Liquid Glass search button).
//

import SwiftUI

struct RootView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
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
        #if DEBUG
        .task { router.openDemoScreen() }
        #endif
    }
}

#Preview {
    RootView().environment(BirthdayStore()).environment(AppRouter.shared)
}
