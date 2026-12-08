//
//  AppRouter.swift
//  Birthday
//
//  Which tab is showing and which person is open, so a notification tap or a widget tap
//  can jump straight to someone's page.
//

import Foundation
import Observation
import UIKit
import UserNotifications

enum AppTab: Hashable { case upcoming, calendar, settings, search }

@MainActor
@Observable
final class AppRouter {
    static let shared = AppRouter()

    var tab: AppTab = .upcoming
    /// Navigation path of the Upcoming tab (BirthdayEntry ids, or `missingBirthdaysRoute`).
    var upcomingPath: [String] = []

    /// Path value for the Missing Birthdays screen (can't collide with entry ids, which start
    /// with "contact:" or "manual:").
    static let missingBirthdaysRoute = "route:missing-birthdays"
    static let hiddenRoute = "route:hidden"

    func open(_ link: DeepLink) {
        tab = .upcoming
        switch link {
        case .person(let id): upcomingPath = [id]
        case .upcoming: upcomingPath = []
        }
    }

    /// One person → their page; several → the list.
    func open(entryIDs: [String]) {
        open(entryIDs.count == 1 ? .person(entryIDs[0]) : .upcoming)
    }

    #if DEBUG
    /// Screenshot runs: `-DemoScreen upcoming|person|calendar|settings|missing|hidden|search`
    /// opens that screen at launch (with `-DemoData YES`).
    func openDemoScreen() {
        guard DemoData.isEnabled, let screen = UserDefaults.standard.string(forKey: "DemoScreen") else { return }
        switch screen {
        case "person": tab = .upcoming; upcomingPath = [DemoData.featuredID]
        case "missing": tab = .upcoming; upcomingPath = [Self.missingBirthdaysRoute]
        case "hidden": tab = .upcoming; upcomingPath = [Self.hiddenRoute]
        case "calendar": tab = .calendar
        case "settings": tab = .settings
        case "search": tab = .search
        default: tab = .upcoming
        }
    }
    #endif

    @discardableResult
    func handle(url: URL) -> Bool {
        guard let link = DeepLink(url: url) else { return false }
        open(link)
        return true
    }
}

/// Keys and identifiers shared by the scheduler and the notification delegate.
enum NotificationKeys {
    static let entryIDs = "entryIDs"
    static let messageNumber = "messageNumber"
    static let messageBody = "messageBody"
    static let messageCategory = "BIRTHDAY_MESSAGE"
    static let messageAction = "MESSAGE"

    /// "Message" button on single-person birthday reminders.
    static var categories: Set<UNNotificationCategory> {
        let message = UNNotificationAction(identifier: messageAction,
                                           title: String(localized: "Message"),
                                           options: [.foreground],
                                           icon: UNNotificationActionIcon(systemImageName: "message.fill"))
        return [UNNotificationCategory(identifier: messageCategory, actions: [message], intentIdentifiers: [])]
    }
}
