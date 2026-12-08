//
//  PassedBirthdays.swift
//  Birthday
//
//  The "Passed" list: birthdays already celebrated this year, most recent first,
//  grouped by month, with how many days ago each one was.
//

import SwiftUI

struct PassedSection: Identifiable {
    struct Item: Identifiable {
        let entry: BirthdayEntry
        let daysAgo: Int
        var id: String { entry.id }
    }

    let month: Int
    let items: [Item]
    var id: Int { month }

    /// Everyone whose day already passed this calendar year, newest first, grouped by month.
    static func group(_ entries: [BirthdayEntry], now: Date, calendar: Calendar = .current) -> [PassedSection] {
        let items = entries
            .compactMap { e in e.daysSincePassed(from: now, calendar: calendar).map { Item(entry: e, daysAgo: $0) } }
            .sorted {
                if $0.daysAgo != $1.daysAgo { return $0.daysAgo < $1.daysAgo }
                return $0.entry.fullName.localizedStandardCompare($1.entry.fullName) == .orderedAscending
            }
        var sections: [PassedSection] = []
        for item in items {
            if let last = sections.last, last.month == item.entry.month {
                sections[sections.count - 1] = PassedSection(month: last.month, items: last.items + [item])
            } else {
                sections.append(PassedSection(month: item.entry.month, items: [item]))
            }
        }
        return sections
    }

    /// "November"
    var title: String {
        var comps = DateComponents(year: 2000, month: month, day: 1)
        comps.calendar = Calendar(identifier: .gregorian)
        return comps.date?.formatted(.dateTime.month(.wide)).localizedCapitalized ?? ""
    }
}

struct PassedRow: View {
    let entry: BirthdayEntry
    let daysAgo: Int
    let now: Date

    var body: some View {
        HStack(spacing: 14) {
            AvatarView(entry: entry, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(entry.fullName)
                        .font(.body.weight(.semibold))
                        .lineLimit(1)
                    if entry.kind != .birthday {
                        Image(systemName: entry.kind.symbol)
                            .font(.caption)
                            .foregroundStyle(.tint)
                            .accessibilityLabel(entry.occasion)
                    }
                }
                Text(verbatim: subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(spacing: -2) {
                Text("\(daysAgo)")
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Text(daysAgo == 1 ? "day ago" : "days ago")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(minWidth: 52)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        let date = entry.occurrenceThisYear(from: now)?
            .formatted(.dateTime.month(.abbreviated).day()) ?? BirthdayFormat.monthDay(entry)
        let occasion = entry.kind == .other ? " · " + entry.occasion : ""
        guard let age = entry.ageThisYear(from: now) else { return date + occasion }
        let turned = entry.kind == .birthday
            ? String(localized: "Turned \(age)")
            : entry.kind.yearsText(age)
        return date + occasion + " · " + turned
    }
}
