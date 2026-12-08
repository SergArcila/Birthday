//
//  DesignSystem.swift
//  Birthday
//
//  Shared visual building blocks: avatars, countdown badges, the hero card and
//  the birthday date fields used by every form.
//

import SwiftUI
import UIKit

// MARK: - Avatar

struct AvatarView: View {
    let name: String
    let initials: String
    let imageData: Data?
    var size: CGFloat = 44

    init(entry: BirthdayEntry, size: CGFloat = 44) {
        self.init(name: entry.fullName, initials: entry.initials, imageData: entry.imageData, size: size)
    }

    init(name: String, initials: String, imageData: Data?, size: CGFloat = 44) {
        self.name = name
        self.initials = initials
        self.imageData = imageData
        self.size = size
    }

    var body: some View {
        Group {
            if let data = imageData, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                InitialsAvatar(name: name, initials: initials, size: size)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

/// Overlapping avatars for several people on the same day.
struct AvatarStack: View {
    let entries: [BirthdayEntry]
    var size: CGFloat = 56

    var body: some View {
        HStack(spacing: -size * 0.15) {
            ForEach(entries.prefix(3)) { entry in
                AvatarView(entry: entry, size: size)
                    .overlay(Circle().stroke(.white.opacity(0.9), lineWidth: 2))
            }
        }
    }
}

// MARK: - Countdown

struct CountdownBadge: View {
    let days: Int

    var body: some View {
        switch days {
        case 0:
            Text("Today")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(.tint, in: .capsule)
        case 1:
            Text("Tomorrow")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tint)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(.tint.opacity(0.15), in: .capsule)
        default:
            VStack(spacing: -2) {
                Text("\(days)")
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                Text(days == 1 ? "day" : "days")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(minWidth: 44)
        }
    }
}

// MARK: - Formatting

enum BirthdayFormat {
    /// "Today", "Tomorrow", "in 5 days".
    static func countdown(_ days: Int) -> String {
        switch days {
        case 0: String(localized: "Today")
        case 1: String(localized: "Tomorrow")
        default: String(localized: "in \(days) days")
        }
    }

    /// "Mar 14": the birthday itself (Feb 29 stays Feb 29).
    static func monthDay(_ entry: BirthdayEntry) -> String {
        var comps = DateComponents(year: 2000, month: entry.month, day: entry.day)
        comps.calendar = Calendar(identifier: .gregorian)
        guard let date = comps.date else { return "\(entry.month)/\(entry.day)" }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }

    /// "Tue, Jan 20": the next day it's celebrated.
    static func nextDay(_ entry: BirthdayEntry, now: Date) -> String {
        guard let next = entry.nextOccurrence(from: now) else { return monthDay(entry) }
        return next.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    /// "Tuesday, January 20".
    static func longDay(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    static func names(_ entries: [BirthdayEntry]) -> String {
        switch entries.count {
        case 0: ""
        case 1: entries[0].kind == .birthday ? entries[0].fullName : entries[0].celebrationName
        case 2: String(localized: "\(entries[0].shortName) & \(entries[1].shortName)")
        default: String(localized: "\(entries[0].shortName) & \(entries.count - 1) others")
        }
    }
}

// MARK: - Messaging

enum Messaging {
    static func smsURL(_ number: String, body: String? = nil) -> URL? {
        let digits = number.filter { "+0123456789".contains($0) }
        guard !digits.isEmpty else { return nil }
        guard let body, !body.isEmpty,
              let encoded = body.addingPercentEncoding(withAllowedCharacters: bodyAllowed)
        else { return URL(string: "sms:\(digits)") }
        return URL(string: "sms:\(digits)&body=\(encoded)")
    }

    /// Unreserved characters only, so "&", "+", "?" and "#" in a message are escaped.
    private static let bodyAllowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))

    static func telURL(_ number: String) -> URL? {
        let digits = number.filter { "+0123456789".contains($0) }
        return digits.isEmpty ? nil : URL(string: "tel:\(digits)")
    }
}

// MARK: - Hero card

/// Big celebratory card at the top of the list: today's birthdays, or the next ones.
struct HeroCard: View {
    @Environment(\.appTheme) private var theme
    let entries: [BirthdayEntry]
    let days: Int
    let now: Date

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                Label(days == 0 ? "Today" : "Next up",
                      systemImage: days == 0 ? "party.popper.fill" : "gift.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .glassEffect(.regular, in: .capsule)
                Spacer()
                if days > 0 {
                    VStack(alignment: .trailing, spacing: -4) {
                        Text("\(days)")
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text(days == 1 ? "day to go" : "days to go")
                            .font(.footnote.weight(.medium))
                            .opacity(0.85)
                    }
                }
            }

            HStack(spacing: 14) {
                AvatarStack(entries: entries, size: entries.count > 1 ? 46 : 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(BirthdayFormat.names(entries))
                        .font(.title2.bold())
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    Text(subtitle)
                        .font(.subheadline)
                        .opacity(0.9)
                }
            }

            if days == 0, entries.count == 1, let number = entries[0].phoneNumbers.first,
               let url = Messaging.smsURL(number, body: firstTemplate(for: entries[0])) {
                Button {
                    openURL(url)
                } label: {
                    Label("Send a message", systemImage: "message.fill")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.mesh, in: .rect(cornerRadius: 32))
        .accessibilityElement(children: .combine)
    }

    /// Birthday Pro: the hero's "Send a message" starts with the first template.
    private func firstTemplate(for entry: BirthdayEntry) -> String? {
        guard ProStatus.isUnlocked else { return nil }
        return MessageTemplates.messages(for: entry, now: now).first
    }

    private var subtitle: String {
        guard let first = entries.first else { return "" }
        if entries.count == 1, first.kind != .birthday {
            let what = first.ageTurning(from: now).map { first.kind.yearsText($0) } ?? first.occasion
            return days == 0
                ? "\(what) · \(String(localized: "Today"))"
                : "\(what) · \(BirthdayFormat.nextDay(first, now: now))"
        }
        if entries.count == 1, let age = first.ageTurning(from: now) {
            return days == 0
                ? String(localized: "Turns \(age) today 🎉")
                : String(localized: "Turns \(age) on \(BirthdayFormat.nextDay(first, now: now))")
        }
        return days == 0
            ? String(localized: "Celebrating today 🎉")
            : BirthdayFormat.nextDay(first, now: now)
    }
}

// MARK: - Birthday date fields (shared by all forms)

/// Month + day pickers with an optional year. Days are limited to the chosen month
/// (Feb allows 29 unless a non-leap year is chosen).
struct BirthdayDateFields: View {
    @Binding var month: Int
    @Binding var day: Int
    @Binding var year: Int?

    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }

    private var daysInMonth: Int {
        let cal = Calendar(identifier: .gregorian)
        let date = cal.date(from: DateComponents(year: year ?? 2000, month: month, day: 1)) ?? Date()
        return cal.range(of: .day, in: .month, for: date)?.count ?? 31
    }

    var body: some View {
        Picker("Month", selection: $month) {
            ForEach(1...12, id: \.self) { m in
                Text(Calendar.current.monthSymbols[m - 1]).tag(m)
            }
        }
        Picker("Day", selection: $day) {
            ForEach(1...daysInMonth, id: \.self) { Text("\($0)").tag($0) }
        }
        Toggle("Include year", isOn: Binding(
            get: { year != nil },
            set: { year = $0 ? (year ?? currentYear - 30) : nil }
        ))
        if let selectedYear = year {
            Picker("Year", selection: Binding(get: { selectedYear }, set: { year = $0 })) {
                ForEach((1900...currentYear).reversed(), id: \.self) { Text(verbatim: String($0)).tag($0) }
            }
        }
    }
}

extension View {
    /// Keeps `day` valid when the month or year changes.
    func clampingDay(month: Int, day: Binding<Int>, year: Int?) -> some View {
        onChange(of: month) { clamp(month: month, day: day, year: year) }
            .onChange(of: year) { clamp(month: month, day: day, year: year) }
    }
}

private func clamp(month: Int, day: Binding<Int>, year: Int?) {
    let cal = Calendar(identifier: .gregorian)
    guard let date = cal.date(from: DateComponents(year: year ?? 2000, month: month, day: 1)),
          let count = cal.range(of: .day, in: .month, for: date)?.count else { return }
    if day.wrappedValue > count { day.wrappedValue = count }
}
