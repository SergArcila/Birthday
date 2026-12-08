//
//  Purchases.swift
//  Birthday
//
//  Birthday Pro (one-time unlock) and the tip jar, with StoreKit 2.
//  Payments are handled entirely by Apple; the app never sees payment details.
//
//  Testing: the shared Birthday scheme runs with Config/Birthday.storekit, so purchases
//  work in the Simulator and on a device from Xcode without App Store Connect.
//

import Foundation
import Observation
import StoreKit
import WidgetKit

enum ProductID {
    static let pro = "SergioArcila.Birthday.pro"
    static let tips = ["SergioArcila.Birthday.tip.small",
                       "SergioArcila.Birthday.tip.medium",
                       "SergioArcila.Birthday.tip.large"]
    static var all: [String] { [pro] + tips }
}

@MainActor
@Observable
final class Purchases {
    static let shared = Purchases()

    enum Outcome: Equatable { case success, pending, cancelled, failed }

    private(set) var proProduct: Product?
    private(set) var tipProducts: [Product] = []
    private(set) var isPro: Bool = ProStatus.isUnlocked
    private(set) var productsFailed = false
    /// Called when Pro turns on or off, so reminders that depend on it can be rebuilt.
    @ObservationIgnored var onProChange: (() -> Void)?

    @ObservationIgnored private var updatesTask: Task<Void, Never>?
    @ObservationIgnored private var started = false

    /// Loads products and entitlements and starts listening for transactions
    /// (purchases approved later, refunds, purchases on another device). Safe to call repeatedly.
    func start() async {
        if !started {
            started = true
            updatesTask = Task { [weak self] in
                for await result in Transaction.updates {
                    await self?.handle(result)
                }
            }
            // Finish any tip that was paid but not finished (e.g. the app quit mid-purchase).
            for await result in Transaction.unfinished {
                await handle(result)
            }
        }
        await loadProducts()
        await refreshEntitlements()
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: ProductID.all)
            proProduct = products.first { $0.id == ProductID.pro }
            tipProducts = products.filter { ProductID.tips.contains($0.id) }.sorted { $0.price < $1.price }
            productsFailed = products.isEmpty
        } catch {
            productsFailed = true
        }
    }

    func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == ProductID.pro,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        setPro(unlocked)
    }

    func purchase(_ product: Product) async -> Outcome {
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else { return .failed }
                await transaction.finish()
                if transaction.productID == ProductID.pro { setPro(true) }
                return .success
            case .pending:
                return .pending            // e.g. Ask to Buy; arrives later via Transaction.updates
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .failed
            }
        } catch {
            return .failed
        }
    }

    /// "Restore Purchases": asks the App Store to sync (may prompt for the Apple Account).
    func restore() async -> Bool {
        try? await AppStore.sync()
        await refreshEntitlements()
        return isPro
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        if transaction.productID == ProductID.pro {
            await refreshEntitlements()   // covers refunds / revocations too
        }
        await transaction.finish()
    }

    private func setPro(_ unlocked: Bool) {
        var value = unlocked
        #if DEBUG
        if let forced = ProStatus.debugOverride { value = forced }
        #endif
        let changed = value != isPro || value != AppGroup.defaults.bool(forKey: ProStatus.key)
        isPro = value
        ProStatus.setUnlocked(value)
        if changed {
            WidgetCenter.shared.reloadAllTimelines()
            onProChange?()
        }
    }
}
