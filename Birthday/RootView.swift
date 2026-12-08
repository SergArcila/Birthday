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
    @Environment(Purchases.self) private var purchases
    @AppStorage(AppTheme.key, store: AppGroup.defaults) private var themeName = AppTheme.sunset.rawValue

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
        .tint(theme.accent)
        .environment(\.appTheme, theme)
        // Menus and other UIKit-backed controls follow the window's tint, not SwiftUI's.
        .onChange(of: theme, initial: true) { _, theme in
            for scene in UIApplication.shared.connectedScenes {
                for window in (scene as? UIWindowScene)?.windows ?? [] {
                    window.tintColor = UIColor(theme.accent)
                }
            }
        }
        #if DEBUG
        .task { router.openDemoScreen() }
        #endif
    }
}

extension RootView {
    private var theme: AppTheme { AppTheme.resolve(themeName, isPro: purchases.isPro) }
}

#Preview {
    RootView().environment(BirthdayStore()).environment(AppRouter.shared).environment(Purchases.shared)
}
