//
//  ProView.swift
//  Birthday
//
//  The Birthday Pro screen (what you get, one-time price, restore), the tip jar,
//  and small helpers for showing Pro-only features to people who don't have Pro yet.
//

import StoreKit
import SwiftUI

struct ProFeature: Identifiable {
    let id: String
    let icon: String
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    static let all: [ProFeature] = [
        ProFeature(id: "themes", icon: "paintpalette.fill", title: "Themes",
                   detail: "Color themes for the app and your widgets."),
        ProFeature(id: "icons", icon: "app.gift.fill", title: "App icons",
                   detail: "Pick a different Home Screen icon."),
        ProFeature(id: "reminders", icon: "bell.badge.fill", title: "Per-person reminders",
                   detail: "An earlier heads-up for the people who matter most."),
        ProFeature(id: "templates", icon: "text.bubble.fill", title: "Message templates",
                   detail: "Send your birthday wishes in one tap."),
        ProFeature(id: "gifts", icon: "gift.fill", title: "Gift tracker",
                   detail: "Ideas, bought and given, year after year."),
        ProFeature(id: "dates", icon: "heart.fill", title: "Anniversaries & more",
                   detail: "Track anniversaries and other yearly dates."),
        ProFeature(id: "zodiac", icon: "sparkles", title: "Zodiac & birthstone",
                   detail: "Their sign, personality, birthstone and gift ideas that fit them."),
    ]
}

struct ProView: View {
    @Environment(Purchases.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @State private var working = false
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(ProFeature.all) { feature in
                            HStack(alignment: .top, spacing: 14) {
                                Image(systemName: feature.icon)
                                    .font(.title3)
                                    .foregroundStyle(.tint)
                                    .frame(width: 32)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(feature.title).font(.headline)
                                    Text(feature.detail).font(.subheadline).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(.background.secondary, in: .rect(cornerRadius: 24))

                    if let message {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(20)
            }
            .safeAreaInset(edge: .bottom) { buyBar }
            .navigationTitle("Birthday Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .task { if purchases.proProduct == nil { await purchases.loadProducts() } }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            ZStack {
                AppTheme.sunset.mesh
                Image(systemName: "gift.fill")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 96, height: 96)
            .clipShape(.rect(cornerRadius: 24))
            Text(purchases.isPro ? "You have Birthday Pro 🎉" : "Make every birthday special")
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
            Text(purchases.isPro ? "Thank you for supporting the app!" : "One-time purchase. Yours forever, no subscription.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    @ViewBuilder private var buyBar: some View {
        VStack(spacing: 10) {
            if purchases.isPro {
                Button { dismiss() } label: {
                    Text("Done").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
            } else {
                Button { Task { await buy() } } label: {
                    Group {
                        if working {
                            ProgressView()
                        } else if let product = purchases.proProduct {
                            Text("Unlock Pro for \(product.displayPrice)")
                        } else {
                            Text("Unlock Pro")
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .disabled(working || purchases.proProduct == nil)

                Button("Restore Purchases") { Task { await restore() } }
                    .font(.subheadline)
                    .disabled(working)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func buy() async {
        guard let product = purchases.proProduct else { return }
        working = true
        defer { working = false }
        switch await purchases.purchase(product) {
        case .success: message = nil
        case .pending: message = String(localized: "Your purchase is waiting for approval.")
        case .cancelled: break
        case .failed: message = String(localized: "The purchase didn’t go through. Please try again.")
        }
    }

    private func restore() async {
        working = true
        defer { working = false }
        message = await purchases.restore()
            ? nil
            : String(localized: "No Birthday Pro purchase found for this Apple Account.")
    }
}

// MARK: - Tip jar

struct TipJarSection: View {
    @Environment(Purchases.self) private var purchases
    @State private var buying: String?
    @State private var thanks = false

    var body: some View {
        Section {
            if purchases.tipProducts.isEmpty {
                Text(purchases.productsFailed ? "Tips aren’t available right now." : "Loading…")
                    .foregroundStyle(.secondary)
            }
            ForEach(purchases.tipProducts, id: \.id) { product in
                Button { Task { await tip(product) } } label: {
                    HStack {
                        Text(product.displayName).foregroundStyle(.primary)
                        Spacer()
                        if buying == product.id {
                            ProgressView()
                        } else {
                            Text(product.displayPrice)
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(.tint.opacity(0.15), in: .capsule)
                        }
                    }
                }
                .disabled(buying != nil)
            }
            if thanks {
                Label("Thank you so much! 💛", systemImage: "heart.fill")
                    .foregroundStyle(.pink)
            }
        } header: {
            Text("Tip Jar")
        } footer: {
            Text("Birthday is made by one person. Tips are optional, unlock nothing, and help keep the app ad-free.")
        }
    }

    private func tip(_ product: Product) async {
        buying = product.id
        defer { buying = nil }
        if await purchases.purchase(product) == .success {
            withAnimation { thanks = true }
        }
    }
}

// MARK: - Pro gating helpers

/// A small "PRO" capsule shown next to locked features.
struct ProBadge: View {
    var body: some View {
        Text("PRO")
            .font(.caption2.weight(.heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(AppTheme.sunset.mesh, in: .capsule)
            .accessibilityLabel("Pro feature")
    }
}

/// A row that explains a Pro feature and opens the Pro screen when tapped.
struct ProTeaserRow: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    var icon = "sparkles"
    @State private var showPro = false

    var body: some View {
        Button { showPro = true } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(.tint).frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title).foregroundStyle(.primary)
                        ProBadge()
                    }
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showPro) { ProView() }
    }
}

#Preview {
    ProView().environment(Purchases.shared)
}
