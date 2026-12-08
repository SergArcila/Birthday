# Birthday (iOS)

A dead-simple SwiftUI app so you never forget a birthday. It reads birthdays from your iPhone Contacts (plus any you add in the app), shows who's coming up, and sends you **one morning reminder** on each birthday. No accounts, no server, no analytics: everything stays on your device.

## Features
- 📇 **Contacts + in-app entries**, merged and de-duplicated (same name and date = same person)
- 🔔 **Morning reminders**: one notification per birthday day at a time you choose (default 9:00 AM), combining everyone, e.g. "🎂 Today: Ana, Carlos, Mom"
- ⏰ **Heads-up reminder** 1, 3 (default) or 7 days before, or off: "In 3 days: Ana's birthday"
- ✨ **Modern iOS 26+ design**: Liquid Glass tab bar, toolbars and buttons, a hero card for today's / the next birthday, contact photos or colorful initials
- 🗂️ **Sections**: Today / This week / This month / Later, with "Today", "Tomorrow", a day countdown and the age they're turning (when the birth year is known)
- 🔍 Dedicated **Search** tab, pull to refresh, swipe to message, and a **detail page** with Message / Call / Edit
- 🗓️ Native **Calendar** tab with a dot on every birthday
- 🎁 **Notes & gift ideas** on each person's page ("Loves roses"), saved only on this iPhone and searchable
- ✏️ Edit or remove birthdays (Contacts or in-app entries) right from the app
- 🐸 Feb 29 birthdays are celebrated on Feb 28 in non-leap years
- 🛡️ **Privacy-first**: no network calls, no tracking, privacy manifest included

## Requirements
- Xcode 26+ (built and tested with Xcode 27 and the iOS 27 SDK)
- iOS 26.0+ deployment target
- No third-party dependencies

## Running on your iPhone
1. Open `Birthday.xcodeproj` in Xcode.
2. Select the **Birthday** target → *Signing & Capabilities* → choose your Team.
3. Plug in your iPhone (or pair it over Wi-Fi), pick it as the run destination, and press **⌘R**.
4. First run only: on the iPhone, trust the developer in *Settings → General → VPN & Device Management*, and enable *Developer Mode* if iOS asks.
5. Allow **Contacts**, then **Notifications** when the app asks.
6. Open ⚙️ Settings in the app → **Send test notification** to check it works.

## How reminders work
iOS lets an app keep at most 64 pending local notifications, so `NotificationScheduler` always schedules a **rolling window of the next 60 reminders**. It rebuilds that window:
- when the app opens or goes to the background
- when Contacts or in-app entries change
- at midnight and when the time zone changes
- in a background app refresh (`BGAppRefreshTask`) that iOS runs periodically

Reminders use "floating" local dates, so 9:00 AM stays 9:00 AM through daylight-saving changes and travel.

## Project structure
```
Birthday/
├─ BirthdayApp.swift              # App entry, scene phase + background refresh hooks
├─ RootView.swift                 # Tabs: Upcoming, Calendar, Settings, Search
├─ DesignSystem.swift             # Avatars, countdown badge, hero card, shared date fields
├─ BirthdayStore.swift            # Loads + merges Contacts and manual entries; triggers rescheduling
├─ BirthdayEntry.swift            # Unified birthday model + de-duplication
├─ BirthdayMath.swift             # Next occurrence, days until, age, Feb 29 handling (pure, tested)
├─ NotificationScheduler.swift    # Reminder planning (pure, tested) + UNUserNotificationCenter
├─ ContentView.swift              # Upcoming tab: hero card, sections, rows
├─ SearchView.swift               # Search tab
├─ BirthdayDetailView.swift       # Person detail: Message / Call / Edit
├─ SettingsView.swift             # Reminder time, heads-up, on/off, test notification
├─ BirthdaysCalendarScreen.swift  # Native SwiftUI month calendar
├─ AddBirthdaySheet.swift, NewContactView.swift, ContactBirthdayEditorView.swift,
│  EditManualBirthdayView.swift, AddManualBirthdayView.swift
├─ ContactsProvider.swift         # Contacts read/write
├─ ManualStore.swift              # In-app entries (UserDefaults, on device)
├─ NotesStore.swift               # Per-person notes / gift ideas (UserDefaults, on device)
└─ PrivacyInfo.xcprivacy          # Privacy manifest: no tracking, no data collected
Config/Birthday-Info.plist        # Background refresh + export-compliance keys
BirthdayTests/                    # Swift Testing unit tests
```

## Tests
```bash
xcodebuild test -project Birthday.xcodeproj -scheme Birthday \
  -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:BirthdayTests
```
They cover next occurrence, year wrap, leap years, DST, ages, de-duplication, notification grouping, the rolling-window limit, and list sections.

## Privacy
- Birthdays are read from the local Contacts database; in-app entries, notes and settings live in UserDefaults on the device (deleting the app deletes them).
- No network calls, no analytics, no tracking. The privacy manifest declares no collected data.

## Roadmap
- 🧩 Lock Screen / Home Screen widget with the next birthdays
- 🌐 English / Spanish localization
- ✍️ "AI birthday text" button

## Troubleshooting
- **Empty list in the Simulator**: the Simulator ships with a few sample contacts; for real data run on your iPhone.
- **No reminders**: check *Settings → Notifications → Birthday* on the iPhone, then use **Send test notification** in the app.
- **Missed the Contacts prompt**: *Settings → Privacy & Security → Contacts → Birthday*.

## License
MIT. Do whatever you want, just don't hold me liable.
