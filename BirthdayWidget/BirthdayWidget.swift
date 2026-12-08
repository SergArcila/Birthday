//
//  BirthdayWidget.swift
//  BirthdayWidget
//
//  Home Screen (small / medium / large) and Lock Screen (circular / rectangular / inline)
//  widgets showing the next birthdays. Reads the snapshot the app writes to the App Group;
//  no Contacts access, no network.
//

import SwiftUI
import WidgetKit

// MARK: - Timeline

struct BirthdayTimelineEntry: TimelineEntry {
    let date: Date
    let upcoming: [WidgetSnapshot.Upcoming]
    /// False when the app hasn't written any data yet (never opened, or no birthdays).
    let hasData: Bool
}

struct BirthdayProvider: TimelineProvider {
    func placeholder(in context: Context) -> BirthdayTimelineEntry {
        Self.sample(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (BirthdayTimelineEntry) -> Void) {
        let now = Date()
        let real = Self.entry(at: now)
        completion(context.isPreview && !real.hasData ? Self.sample(at: now) : real)
    }

    /// One entry per day for the next week (each at local midnight), then ask again.
    func getTimeline(in context: Context, completion: @escaping (Timeline<BirthdayTimelineEntry>) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        var entries = [Self.entry(at: now)]
        var day = calendar.startOfDay(for: now)
        for _ in 0..<7 {
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            entries.append(Self.entry(at: next))
            day = next
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    static func entry(at date: Date) -> BirthdayTimelineEntry {
        guard let snapshot = WidgetSnapshot.load(), !snapshot.people.isEmpty else {
            return BirthdayTimelineEntry(date: date, upcoming: [], hasData: false)
        }
        return BirthdayTimelineEntry(date: date, upcoming: snapshot.upcoming(from: date, limit: 8), hasData: true)
    }

    /// Shown in the widget gallery before the app has data.
    static func sample(at date: Date) -> BirthdayTimelineEntry {
        let cal = Calendar.current
        func person(_ name: String, _ initials: String, inDays: Int, year: Int?, note: String? = nil) -> WidgetPerson {
            let d = cal.date(byAdding: .day, value: inDays, to: date) ?? date
            return WidgetPerson(id: "sample:\(name)", name: name,
                                shortName: name.components(separatedBy: " ").first ?? name,
                                initials: initials, month: cal.component(.month, from: d),
                                day: cal.component(.day, from: d), year: year, note: note)
        }
        let snapshot = WidgetSnapshot(people: [
            person("Mom", "M", inDays: 0, year: 1966, note: String(localized: "Loves roses 🌹")),
            person("Ana García", "AG", inDays: 3, year: 1994),
            person("Carlos Ruiz", "CR", inDays: 12, year: nil),
            person("Grandpa", "G", inDays: 25, year: 1948),
            person("Lucía Torres", "LT", inDays: 40, year: 2001),
        ])
        return BirthdayTimelineEntry(date: date, upcoming: snapshot.upcoming(from: date, calendar: cal), hasData: true)
    }
}

// MARK: - Formatting

enum WidgetText {
    static func countdown(_ days: Int) -> String {
        switch days {
        case 0: String(localized: "Today")
        case 1: String(localized: "Tomorrow")
        default: String(localized: "In \(days) days")
        }
    }

    static func shortCountdown(_ days: Int) -> String {
        switch days {
        case 0: String(localized: "Today")
        case 1: String(localized: "Tmrw")
        default: String(localized: "\(days)d")
        }
    }

    static func date(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    /// "Jan 20": fits narrow rows.
    static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    static func detail(_ item: WidgetSnapshot.Upcoming) -> String {
        if let age = item.age {
            return (item.person.kind ?? .birthday).yearsText(age, today: item.days == 0)
        }
        return date(item.date)
    }
}

// MARK: - Views

struct BirthdayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BirthdayTimelineEntry

    var body: some View {
        Group {
            if !entry.hasData {
                EmptyWidgetView(family: family)
            } else {
                switch family {
                case .systemSmall: SmallView(entry: entry)
                case .systemMedium: MediumView(entry: entry)
                case .systemLarge: LargeView(entry: entry)
                case .accessoryCircular: CircularView(entry: entry)
                case .accessoryRectangular: RectangularView(entry: entry)
                case .accessoryInline: InlineView(entry: entry)
                default: SmallView(entry: entry)
                }
            }
        }
        .containerBackground(for: .widget) { WidgetBackground(family: family) }
    }
}

private struct WidgetBackground: View {
    let family: WidgetFamily
    var body: some View {
        switch family {
        case .systemSmall, .systemMedium: Theme.celebrationMesh
        case .systemLarge: Color(.systemBackground)
        default: Color.clear
        }
    }
}

/// Everyone celebrating on the soonest day.
private func firstGroup(_ entry: BirthdayTimelineEntry) -> [WidgetSnapshot.Upcoming] {
    guard let first = entry.upcoming.first else { return [] }
    return entry.upcoming.filter { $0.days == first.days }
}

private func names(_ group: [WidgetSnapshot.Upcoming]) -> String {
    switch group.count {
    case 0: ""
    case 1: group[0].person.displayName
    case 2: String(localized: "\(group[0].person.shortName) & \(group[1].person.shortName)")
    default: String(localized: "\(group[0].person.shortName) & \(group.count - 1) more")
    }
}

private func link(for group: [WidgetSnapshot.Upcoming]) -> URL {
    group.count == 1 ? DeepLink.person(group[0].person.id).url : DeepLink.upcoming.url
}

// Home Screen

private struct HeroBlock: View {
    let group: [WidgetSnapshot.Upcoming]
    var avatarSize: CGFloat = 40
    var showNote = true

    var body: some View {
        let first = group[0]
        VStack(alignment: .leading, spacing: 6) {
            Text(WidgetText.countdown(first.days).uppercased())
                .font(.caption.weight(.heavy))
                .opacity(0.9)
                .widgetAccentable()
            // Small overlap so two-letter initials on stacked avatars stay readable.
            let size = group.count > 1 ? avatarSize * 0.85 : avatarSize
            HStack(spacing: -size * 0.15) {
                ForEach(group.prefix(3), id: \.person.id) { item in
                    InitialsAvatar(name: item.person.name, initials: item.person.initials, size: size)
                        .overlay(Circle().stroke(.white.opacity(0.9), lineWidth: 1.5))
                }
            }
            Spacer(minLength: 0)
            Text(names(group))
                .font(.headline.weight(.bold))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if group.count == 1, showNote, let note = first.person.note {
                Text("🎁 \(note)")
                    .font(.caption2.weight(.medium))
                    .lineLimit(1)
                    .opacity(0.9)
            } else {
                Text(group.count == 1 ? WidgetText.detail(first) : WidgetText.date(first.date))
                    .font(.caption.weight(.medium))
                    .opacity(0.9)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct SmallView: View {
    let entry: BirthdayTimelineEntry
    var body: some View {
        let group = firstGroup(entry)
        HeroBlock(group: group)
            .widgetURL(link(for: group))
    }
}

private struct MediumView: View {
    let entry: BirthdayTimelineEntry
    var body: some View {
        let group = firstGroup(entry)
        let rest = entry.upcoming.dropFirst(group.count).prefix(3)
        HStack(spacing: 14) {
            Link(destination: link(for: group)) {
                HeroBlock(group: group, avatarSize: 44)
            }
            if !rest.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(rest), id: \.person.id) { item in
                        Link(destination: DeepLink.person(item.person.id).url) {
                            HStack(spacing: 8) {
                                InitialsAvatar(name: item.person.name, initials: item.person.initials, size: 26)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(item.person.shortName)
                                        .font(.subheadline.weight(.semibold))
                                        .lineLimit(1)
                                    Text(WidgetText.shortDate(item.date))
                                        .font(.caption2)
                                        .opacity(0.85)
                                }
                                Spacer(minLength: 4)
                                Text(WidgetText.shortCountdown(item.days))
                                    .font(.caption.weight(.bold))
                                    .monospacedDigit()
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(.white.opacity(0.18), in: .rect(cornerRadius: 16))
                .foregroundStyle(.white)
            }
        }
    }
}

private struct LargeView: View {
    let entry: BirthdayTimelineEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Upcoming Birthdays", systemImage: "gift.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.current.accent)
                    .widgetAccentable()
                Spacer()
            }
            ForEach(entry.upcoming.prefix(6), id: \.person.id) { item in
                Link(destination: DeepLink.person(item.person.id).url) {
                    HStack(spacing: 12) {
                        InitialsAvatar(name: item.person.name, initials: item.person.initials, size: 38)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.person.displayName)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                            Text(item.person.note.map { "🎁 \($0)" } ?? WidgetText.detail(item))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 6)
                        Text(WidgetText.shortCountdown(item.days))
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(item.days == 0 ? .white : .primary)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(item.days == 0 ? AnyShapeStyle(AppTheme.current.accent) : AnyShapeStyle(.fill.tertiary),
                                        in: .capsule)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }
}

// Lock Screen

private struct CircularView: View {
    let entry: BirthdayTimelineEntry
    var body: some View {
        let first = entry.upcoming[0]
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: first.days == 0 ? "party.popper.fill" : "gift.fill")
                    .font(.caption)
                    .widgetAccentable()
                if first.days == 0 {
                    Text(first.person.initials).font(.headline)
                } else {
                    Text("\(first.days)").font(.title3.weight(.bold)).monospacedDigit()
                }
            }
        }
        .widgetURL(link(for: firstGroup(entry)))
        .accessibilityLabel("\(first.person.name), \(WidgetText.countdown(first.days))")
    }
}

private struct RectangularView: View {
    let entry: BirthdayTimelineEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(Array(entry.upcoming.prefix(3).enumerated()), id: \.element.person.id) { index, item in
                HStack(spacing: 4) {
                    if index == 0 { Image(systemName: "gift.fill").widgetAccentable() }
                    Text(item.person.shortName)
                        .fontWeight(index == 0 ? .bold : .regular)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(WidgetText.shortCountdown(item.days))
                        .fontWeight(index == 0 ? .bold : .regular)
                        .monospacedDigit()
                }
                .font(index == 0 ? .headline : .caption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(link(for: firstGroup(entry)))
    }
}

private struct InlineView: View {
    let entry: BirthdayTimelineEntry
    var body: some View {
        let group = firstGroup(entry)
        let first = group[0]
        Label {
            Text(first.days == 0
                 ? String(localized: "Today: \(names(group))")
                 : "\(names(group)) · \(WidgetText.countdown(first.days))")
        } icon: {
            Image(systemName: "gift.fill")
        }
    }
}

private struct EmptyWidgetView: View {
    let family: WidgetFamily
    var body: some View {
        switch family {
        case .accessoryInline:
            Label("No birthdays yet", systemImage: "gift")
        case .accessoryCircular:
            ZStack { AccessoryWidgetBackground(); Image(systemName: "gift") }
        case .accessoryRectangular:
            Label("Open Birthday to add birthdays", systemImage: "gift")
                .font(.caption)
        default:
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "gift.fill").font(.title2)
                Spacer(minLength: 0)
                Text("No birthdays yet").font(.headline)
                Text("Open Birthday to add some.").font(.caption).opacity(0.9)
            }
            .foregroundStyle(family == .systemLarge ? AnyShapeStyle(.primary) : AnyShapeStyle(.white))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Widget

struct BirthdayWidget: Widget {
    let kind = "BirthdayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BirthdayProvider()) { entry in
            BirthdayWidgetView(entry: entry)
        }
        .configurationDisplayName("Upcoming Birthdays")
        .description("See whose birthday is next, with your gift ideas.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct BirthdayWidgetBundle: WidgetBundle {
    var body: some Widget {
        BirthdayWidget()
    }
}

#Preview(as: .systemSmall) { BirthdayWidget() } timeline: { BirthdayProvider.sample(at: .now) }
#Preview(as: .systemMedium) { BirthdayWidget() } timeline: { BirthdayProvider.sample(at: .now) }
#Preview(as: .accessoryRectangular) { BirthdayWidget() } timeline: { BirthdayProvider.sample(at: .now) }
