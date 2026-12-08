//
//  BirthdayInsightsView.swift
//  Birthday
//
//  Birthday Pro: zodiac sign, traits, gift ideas, birthstone, birth flower and more.
//

import SwiftUI

/// The row on a person's page that opens their insights (or the Pro teaser).
struct BirthdayInsightsRow: View {
    let entry: BirthdayEntry
    @Environment(Purchases.self) private var purchases

    var body: some View {
        Section {
            if purchases.isPro {
                let insights = BirthdayInsights(entry)
                NavigationLink {
                    BirthdayInsightsView(entryID: entry.id)
                } label: {
                    HStack(spacing: 12) {
                        Text(verbatim: insights.sign.symbol)
                            .font(.title2)
                            .foregroundStyle(.tint)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: insights.sign.name)
                            Text(verbatim: "\(insights.stone.emoji) \(insights.stone.name) · \(insights.sign.traits.prefix(2).joined(separator: ", "))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } else {
                ProTeaserRow(title: "Zodiac & birthstone",
                             detail: "Their sign, personality, birthstone and gift ideas that fit them.",
                             icon: "sparkles")
            }
        }
    }
}

struct BirthdayInsightsView: View {
    let entryID: String
    @Environment(BirthdayStore.self) private var store
    @State private var added: Set<String> = []

    var body: some View {
        if let entry = store.allEntries.first(where: { $0.id == entryID }) {
            content(entry, BirthdayInsights(entry))
        } else {
            ContentUnavailableView("Birthday removed", systemImage: "person.crop.circle.badge.xmark")
        }
    }

    private func content(_ entry: BirthdayEntry, _ insights: BirthdayInsights) -> some View {
        let sign = insights.sign
        return List {
            Section {
                VStack(spacing: 8) {
                    Text(verbatim: sign.symbol)
                        .font(.system(size: 64))
                        .foregroundStyle(.tint)
                    Text(verbatim: sign.name)
                        .font(.title.bold())
                    Text(verbatim: sign.dateRange)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section("Personality") {
                Text(verbatim: sign.meaning)
                Text(verbatim: sign.traits.joined(separator: " · "))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tint)
                LabeledContent("Element", value: "\(sign.elementEmoji) \(sign.elementName)")
                LabeledContent("Ruling planet", value: sign.planet.localizedCapitalized)
            }

            Section {
                ForEach(insights.giftIdeas, id: \.self) { idea in
                    HStack {
                        Text(verbatim: idea)
                        Spacer()
                        Button {
                            addGift(idea, for: entry)
                        } label: {
                            Image(systemName: isOnList(idea, entry) ? "checkmark.circle.fill" : "plus.circle")
                                .imageScale(.large)
                        }
                        .buttonStyle(.borderless)
                        .disabled(isOnList(idea, entry))
                        .accessibilityLabel(isOnList(idea, entry) ? "On gift list" : "Add to gift list")
                    }
                }
            } header: {
                Text("Gift ideas for a \(sign.name)")
            } footer: {
                Text("Tap + to add an idea to \(entry.shortName)’s gift list.")
            }

            Section("Birthstone") {
                LabeledContent("Stone", value: "\(insights.stone.emoji) \(insights.stone.name)")
                Text(verbatim: insights.stone.meaning)
                    .foregroundStyle(.secondary)
            }

            Section("More") {
                LabeledContent("Birth flower", value: "🌸 \(insights.flower.name)")
                Text(verbatim: insights.flower.meaning)
                    .foregroundStyle(.secondary)
                if let animal = insights.chineseZodiac {
                    LabeledContent("Chinese zodiac", value: "\(animal.emoji) \(animal.name)")
                    Text(verbatim: animal.traits)
                        .foregroundStyle(.secondary)
                }
                if let bornOn = insights.bornOn {
                    LabeledContent("Born on a", value: bornOn)
                }
            }

            Section {
            } footer: {
                if entry.year == nil {
                    Text("Add \(entry.shortName)’s birth year to see their Chinese zodiac and the day they were born. Just for fun.")
                } else {
                    Text("Just for fun.")
                }
            }
        }
        .navigationTitle(entry.shortName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func isOnList(_ idea: String, _ entry: BirthdayEntry) -> Bool {
        added.contains(idea) || store.gifts(for: entry).contains { $0.title == idea }
    }

    private func addGift(_ idea: String, for entry: BirthdayEntry) {
        guard !isOnList(idea, entry) else { return }
        store.setGifts(store.gifts(for: entry) + [GiftItem(title: idea)], for: entry)
        added.insert(idea)
    }
}
