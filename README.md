# Birthday (iOS)

A dead-simple SwiftUI app so you never forget a birthday. It reads birthdays from your iPhone Contacts (plus any you add in the app), shows who's coming up, and sends you **one morning reminder** on each birthday. No accounts, no server, no analytics: everything stays on your device.

## Features
- 📇 **Contacts + in-app entries**, merged and de-duplicated (same name and date = same person)
- 🔔 **Morning reminders**: one notification per birthday day at a time you choose (default 9:00 AM), combining everyone, e.g. "🎂 Today: Ana, Carlos, Mom"
- ⏰ **Heads-up reminder** 1, 3 (default), 7 or 14 days before, or off: "In 3 days: Ana's birthday", with your gift idea in the body ("🎁 Loves roses")
- 👆 **Tap a reminder** to open that person; single-person reminders get a **Message** button
- 🧩 **Widgets**: Home Screen (small, medium, large) and Lock Screen (circular, rectangular, inline); tap a person to open them
- ❓ **Missing birthdays**: contacts without a birthday, to fill in quickly
- ⏪ **Passed**: switch the Birthdays list to see whose birthday already happened this year and how many days ago
- 🙈 **Hide people**: swipe to hide someone you don’t want reminders for; unhide them from **Hidden**
- 💾 **Backup**: export / import your in-app birthdays and notes as a JSON file you keep
- 🌐 **English and Spanish**
- ✨ **Modern iOS 26+ design**: Liquid Glass tab bar, toolbars and buttons, a hero card for today's / the next birthday, contact photos or colorful initials
- 🗂️ **Sections**: Today / This week / This month / Later, with "Today", "Tomorrow", a day countdown and the age they're turning (when the birth year is known)
- 🔍 Dedicated **Search** tab, pull to refresh, swipe to message, and a **detail page** with Message / Call / Edit
- 🗓️ Native **Calendar** tab with a dot on every birthday
- 🎁 **Notes & gift ideas** on each person's page ("Loves roses"), saved only on this iPhone and searchable
- ✏️ Edit or remove birthdays (Contacts or in-app entries) right from the app; in-app entries can have a phone number
- 🐸 Feb 29 birthdays are celebrated on Feb 28 in non-leap years
- 🛡️ **Privacy-first**: no servers, no tracking, privacy manifest included

### Birthday Pro ($4.99 one-time In-App Purchase) and Tip Jar
- 🎨 Themes (app tint, hero card, widgets) and 4 alternate app icons
- 🔔 Per-person heads-up (e.g. a month before for Mom) on top of the global one
- 💬 Message templates with `{name}` / `{age}`, used by the Message button and the reminder's Message action
- 🎁 Gift tracker: idea → bought → given, prices, "spent this year", included in backups
- 💍 Anniversaries and other yearly dates for "In App Only" entries
- ✨ Zodiac & birthstone: sign, personality, element, gift ideas that fit (add them to the gift tracker in one tap), birthstone, birth flower, Chinese zodiac and the weekday they were born
- ☕️ Tip jar with three consumable tips; Restore Purchases in Settings

Purchases use StoreKit 2 only (no receipt server). Testing:
- **From Xcode (⌘R)** the shared *Birthday* scheme uses `Config/Birthday.storekit`, so purchases work in the Simulator or on your iPhone without App Store Connect. Manage or refund test purchases in Xcode → *Debug → StoreKit → Manage Transactions*.
- **Debug launch arguments**: `-ProUnlocked YES` / `NO` forces Pro on or off; `-DemoData YES` loads sample people.

## Requirements
- Xcode 26+ (built and tested with Xcode 27 and the iOS 27 SDK)
- iOS 26.0+ deployment target
- No third-party dependencies

## Running on your iPhone
The widget shares data with the app through an **App Group** (`group.SergioArcila.Birthday`), and App Groups need a paid Apple Developer Program membership. With a free Apple ID, Xcode can't sign the app for a device; the Simulator works either way.

1. Open `Birthday.xcodeproj` in Xcode.
2. Select the **Birthday** target → *Signing & Capabilities* → choose your (paid) Team, with *Automatically manage signing* on. Do the same for the **BirthdayWidget** target. Xcode registers both bundle IDs and the App Group for you.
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
├─ BirthdayApp.swift              # App entry, scene phase, background refresh, notification taps
├─ AppRouter.swift                # Selected tab + navigation path (deep links, notification taps)
├─ RootView.swift                 # Tabs: Upcoming, Calendar, Settings, Search
├─ DesignSystem.swift             # Avatars, countdown badge, hero card, shared date fields
├─ BirthdayStore.swift            # Loads + merges Contacts and manual entries; triggers rescheduling
├─ BirthdayEntry.swift            # Unified birthday model + de-duplication
├─ NotificationScheduler.swift    # Reminder planning (pure, tested) + UNUserNotificationCenter
├─ ContentView.swift              # Upcoming tab: hero card, sections, rows
├─ SearchView.swift               # Search tab
├─ BirthdayDetailView.swift       # Person detail: Message / Call / Edit
├─ SettingsView.swift             # Reminder time, heads-up, on/off, test notification, backup
├─ MissingBirthdaysView.swift     # Contacts without a birthday
├─ Backup.swift                   # Backup export / import / merge (tested)
├─ DemoData.swift                 # Debug-only sample people for screenshots
├─ BirthdaysCalendarScreen.swift  # Native SwiftUI month calendar
├─ AddBirthdaySheet.swift, NewContactView.swift, ContactBirthdayEditorView.swift,
│  EditManualBirthdayView.swift, AddManualBirthdayView.swift
├─ ContactsProvider.swift         # Contacts read/write
├─ ManualStore.swift              # In-app entries (App Group UserDefaults, on device)
├─ NotesStore.swift               # Per-person notes / gift ideas (App Group UserDefaults, on device)
├─ Localizable.xcstrings, InfoPlist.xcstrings   # English + Spanish
└─ PrivacyInfo.xcprivacy          # Privacy manifest: no tracking, no data collected
BirthdayWidget/                   # WidgetKit extension (reads the snapshot, never Contacts)
Shared/                           # Compiled into both app and widget:
├─ BirthdayMath.swift             #   next occurrence, days until, age, Feb 29 (pure, tested)
├─ AppGroup.swift                 #   shared container + one-time migration from old storage
├─ WidgetSnapshot.swift           #   the widget's copy of names, dates and first note lines
├─ DeepLink.swift                 #   birthdayreminders://person?id=… URLs
└─ Theme.swift                    #   colors and initials avatars
Config/                           # Info.plists and entitlements (App Group) for app and widget
BirthdayTests/                    # Swift Testing unit tests
AppStore/Listing.md               # App Store text: name, subtitle, description, keywords, privacy answers
AppStore/Screenshots/             # Screenshots made by Tools/Screenshots/capture.sh
docs/                             # Support page and privacy policy (for GitHub Pages)
```

## Tests
```bash
xcodebuild test -project Birthday.xcodeproj -scheme Birthday \
  -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:BirthdayTests
```
They cover next occurrence, year wrap, leap years, DST, ages, de-duplication, notification grouping, the rolling-window limit, list sections, gift notes in reminders, deep links, the widget snapshot, backup merge, the App Group migration, and Birthday Pro: per-person reminders, message templates, SMS escaping, anniversaries, the gift tracker, theme gating, zodiac/Chinese zodiac/birthstones; plus hidden people and the Passed list. Purchases themselves are tested by hand from Xcode with the StoreKit configuration.

## App Store
Everything for the submission is in [`AppStore/Listing.md`](AppStore/Listing.md). Screenshots with sample people (never your contacts):
```bash
Tools/Screenshots/capture.sh                  # 6.9" iPhone, English
LANG_CODE=es Tools/Screenshots/capture.sh     # Spanish
```
The privacy policy and support page live in `docs/`; turn on GitHub Pages (branch `main`, folder `/docs`) to publish them.

## Privacy
- Birthdays are read from the local Contacts database; in-app entries, notes and settings live in UserDefaults on the device, in an App Group shared only with the widget (deleting the app deletes them).
- The widget gets a small snapshot (names, dates, first line of notes) from the app and never reads Contacts itself.
- No servers, no analytics, no tracking. The only network use is StoreKit talking to Apple for In-App Purchases. The privacy manifest declares no collected data.

## Roadmap
- ✍️ "AI birthday text" button
- 📱 iPad layout (the app is iPhone-only for now)

## Troubleshooting
- **Empty list in the Simulator**: the Simulator ships with a few sample contacts; for real data run on your iPhone.
- **No reminders**: check *Settings → Notifications → Birthday* on the iPhone, then use **Send test notification** in the app.
- **Missed the Contacts prompt**: *Settings → Privacy & Security → Contacts → Birthday*.

## License
MIT. Do whatever you want, just don't hold me liable.
