//
//  BirthdaysCalendarScreen.swift
//  Birthday
//
//  Native SwiftUI month calendar (no third-party dependency). Days with birthdays
//  get a dot; tap a day to see who's celebrating.
//

import SwiftUI

struct BirthdaysCalendarScreen: View {
    @Environment(BirthdayStore.self) private var store

    @State private var month: Date = Calendar.current.startOfMonth(for: Date())
    @State private var selected: Date = Calendar.current.startOfDay(for: Date())
    @State private var direction: Edge = .trailing

    private var calendar: Calendar { .current }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    monthCard
                        .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                }

                Section {
                    let people = NotificationScheduler.celebrating(on: selected, in: store.entries, calendar: calendar)
                    if people.isEmpty {
                        Text("No birthdays")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(people) { entry in
                            NavigationLink(value: entry.id) {
                                BirthdayRow(entry: entry, now: store.now)
                            }
                        }
                    }
                } header: {
                    Text(BirthdayFormat.longDay(selected))
                        .font(.title3.bold())
                        .foregroundStyle(.primary)
                        .textCase(nil)
                }
            }
            .navigationTitle("Calendar")
            .navigationDestination(for: String.self) { BirthdayDetailView(entryID: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Today") { jump(to: store.now) }
                        .disabled(calendar.isDate(selected, inSameDayAs: store.now)
                                  && calendar.isDate(month, equalTo: store.now, toGranularity: .month))
                }
            }
        }
    }

    // MARK: - Month card

    private var monthCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text(month.formatted(.dateTime.month(.wide).year()))
                    .font(.title2.bold())
                    .contentTransition(.numericText())
                Spacer()
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        Button { change(by: -1) } label: { Image(systemName: "chevron.left").frame(width: 20, height: 20) }
                            .accessibilityLabel("Previous month")
                        Button { change(by: 1) } label: { Image(systemName: "chevron.right").frame(width: 20, height: 20) }
                            .accessibilityLabel("Next month")
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                }
            }

            HStack(spacing: 0) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            grid
                .id(month)
                .transition(.push(from: direction))
        }
        .gesture(
            DragGesture(minimumDistance: 30).onEnded { value in
                if value.translation.width < -40 { change(by: 1) }
                if value.translation.width > 40 { change(by: -1) }
            }
        )
    }

    private var grid: some View {
        let days = daysInMonth
        let birthdays = birthdayCounts(for: days)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 6) {
            ForEach(0..<leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 44) }
            ForEach(days, id: \.self) { day in
                DayCell(date: day,
                        isSelected: calendar.isDate(day, inSameDayAs: selected),
                        isToday: calendar.isDate(day, inSameDayAs: store.now),
                        birthdays: birthdays[day] ?? 0)
                    .onTapGesture {
                        withAnimation(.snappy) { selected = day }
                    }
            }
        }
    }

    // MARK: - Date helpers

    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    private var daysInMonth: [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        return range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: month) }
    }

    private var leadingBlanks: Int {
        (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
    }

    private func birthdayCounts(for days: [Date]) -> [Date: Int] {
        var counts: [Date: Int] = [:]
        for day in days {
            let n = store.entries.filter {
                BirthdayMath.isCelebrated(month: $0.month, day: $0.day, on: day, calendar: calendar)
            }.count
            if n > 0 { counts[day] = n }
        }
        return counts
    }

    private func change(by months: Int) {
        guard let next = calendar.date(byAdding: .month, value: months, to: month) else { return }
        direction = months > 0 ? .trailing : .leading
        withAnimation(.snappy) {
            month = next
            if !calendar.isDate(selected, equalTo: next, toGranularity: .month) {
                selected = next
            }
        }
    }

    private func jump(to date: Date) {
        let target = calendar.startOfMonth(for: date)
        direction = target > month ? .trailing : .leading
        withAnimation(.snappy) {
            month = target
            selected = calendar.startOfDay(for: date)
        }
    }
}

private struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let birthdays: Int

    var body: some View {
        VStack(spacing: 3) {
            Text(date.formatted(.dateTime.day()))
                .font(.body.weight(isToday || isSelected ? .semibold : .regular))
                .monospacedDigit()
                .foregroundStyle(isSelected ? AnyShapeStyle(.white) : isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: 36, height: 36)
                .background {
                    if isSelected {
                        Circle().fill(.tint)
                    } else if birthdays > 0 {
                        Circle().fill(.tint.opacity(0.12))
                    }
                }
            Circle()
                .fill(birthdays > 0 ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear))
                .frame(width: 5, height: 5)
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(date.formatted(date: .complete, time: .omitted)))
        .accessibilityValue(birthdays > 0 ? Text("\(birthdays) birthdays") : Text(verbatim: ""))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        self.date(from: dateComponents([.year, .month], from: date)) ?? startOfDay(for: date)
    }
}
