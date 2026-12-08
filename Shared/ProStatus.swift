//
//  ProStatus.swift
//  Shared by the app and the widget
//
//  Whether Birthday Pro is unlocked. The app's source of truth is StoreKit
//  (`Transaction.currentEntitlements`); this cached copy in the App Group lets the widget
//  and the notification scheduler check it without StoreKit.
//

import Foundation

enum ProStatus {
    static let key = "pro_unlocked_v1"

    static var isUnlocked: Bool {
        #if DEBUG
        // Testing: launch with `-ProUnlocked YES` (or NO) to force it.
        if let forced = debugOverride { return forced }
        #endif
        return AppGroup.defaults.bool(forKey: key)
    }

    static func setUnlocked(_ unlocked: Bool) {
        AppGroup.defaults.set(unlocked, forKey: key)
    }

    #if DEBUG
    static var debugOverride: Bool? {
        UserDefaults.standard.object(forKey: "ProUnlocked") == nil
            ? nil : UserDefaults.standard.bool(forKey: "ProUnlocked")
    }
    #endif
}
