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
            RootView()
                .environment(store)
                .environment(AppRouter.shared)
                .environment(Purchases.shared)
                .task { await store.reload() }
                .task {
                    // Pro changes which reminders exist (per-person heads-ups), so rebuild them.
                    Purchases.shared.onProChange = {
                        if !Purchases.shared.isPro { AppIconChoice.resetIfNeeded() }
                        Task { await store.rescheduleNotifications() }
                    }
                    await Purchases.shared.start()
                }
                .onOpenURL { AppRouter.shared.handle(url: $0) }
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
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.setNotificationCategories(NotificationKeys.categories)
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    /// Tap → open the person (or the list); "Message" → open Messages to that number.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        let ids = info[NotificationKeys.entryIDs] as? [String] ?? []
        let number = info[NotificationKeys.messageNumber] as? String
        let body = info[NotificationKeys.messageBody] as? String
        let action = response.actionIdentifier
        await MainActor.run {
            if action == NotificationKeys.messageAction, let number, let url = Messaging.smsURL(number, body: body) {
                UIApplication.shared.open(url)
            } else if !ids.isEmpty {
                AppRouter.shared.open(entryIDs: ids)
            }
        }
    }
}
