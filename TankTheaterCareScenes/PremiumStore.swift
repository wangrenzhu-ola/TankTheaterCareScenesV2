import Foundation
import Combine
import StoreKit

@MainActor
final class PremiumStore: ObservableObject {
    static let premiumProductID = "com.tanktheater.carescenes.premium.unlock"

    @Published private(set) var products: [Product] = []
    @Published var isPremiumUnlocked: Bool { didSet { defaults.set(isPremiumUnlocked, forKey: premiumKey) } }
    @Published var message = "StoreKit 2 not loaded yet. The first Care Scene remains free."

    private let defaults: UserDefaults
    private let premiumKey = "tanktheater.v2.premium.unlocked"
    private var updatesTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isPremiumUnlocked = defaults.bool(forKey: premiumKey)
        updatesTask = Task { await listenForTransactions() }
    }

    deinit { updatesTask?.cancel() }

    func loadProducts() async {
        do {
            products = try await Product.products(for: [Self.premiumProductID])
            message = products.isEmpty
                ? "Purchase fallback: StoreKit catalog unavailable; your Care Scenes stay safe."
                : "Premium catalog loaded from StoreKit 2."
        } catch {
            message = "Purchase fallback: StoreKit is unavailable. Your first Care Scene stays free."
        }
    }

    func purchasePremium() async {
        guard let product = products.first else {
            message = "Purchase fallback: StoreKit product is unavailable in this environment."
            return
        }
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                isPremiumUnlocked = true
                await transaction.finish()
                message = "Premium unlocked. Multiple tanks, export, history, and stage themes are now available."
            case .success(.unverified):
                message = "Purchase could not be verified. Try again."
            case .pending:
                message = "Purchase pending. Your Care Scenes remain available."
            case .userCancelled:
                message = "Purchase cancelled. The free one-tank loop remains available."
            @unknown default:
                message = "Purchase fallback: StoreKit returned an unknown state."
            }
        } catch {
            message = "Purchase fallback: StoreKit failed. Try again later."
        }
    }

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            var restored = false
            for await result in Transaction.currentEntitlements {
                if case .verified(let transaction) = result, transaction.productID == Self.premiumProductID {
                    restored = true
                    isPremiumUnlocked = true
                }
            }
            message = restored ? "Premium restored." : "No Premium purchase found to restore."
        } catch {
            message = "Restore failed. Retry when StoreKit is available; local entitlements stay intact."
        }
    }

    private func listenForTransactions() async {
        for await result in Transaction.updates {
            if case .verified(let transaction) = result, transaction.productID == Self.premiumProductID {
                isPremiumUnlocked = true
                await transaction.finish()
            }
        }
    }
}
