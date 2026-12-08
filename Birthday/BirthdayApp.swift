//
//  BirthdayApp.swift
//  Birthday
//
//  Created by Sergio Arcila on 8/19/25.
//
import SwiftUI
import UserNotifications

@main
struct BirthdayApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = BirthdayStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .task { await store.reload() }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                Task { await store.reload() }
            case .background:
                BirthdayStore.scheduleBackgroundRefresh()
                Task { await store.rescheduleNotifications() }
            default:
                break
            }
        }
        .backgroundTask(.appRefresh(BirthdayStore.refreshTaskIdentifier)) {
            await store.backgroundRefresh()
        }
    }
}

/// Lets reminders (and the test notification) show as banners while the app is open.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
