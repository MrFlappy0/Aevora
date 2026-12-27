import Foundation
import Observation
import StoreKit

/// Aevora Plus entitlement. Nothing is ever locked unless the store can actually sell it,
/// and people who already used Aevora keep every feature they had.
@MainActor @Observable
final class PlusStore {
    static let shared = PlusStore()
    static let productIDs = [
        "com.theonoel.Aevora.plus.monthly",
        "com.theonoel.Aevora.plus.yearly",
        "com.theonoel.Aevora.plus.lifetime"
    ]
    static let grandfatheredKey = "plus.grandfathered.v1"

    private(set) var products: [Product] = []
    private(set) var purchased = false
    private(set) var message: String?
    private let defaults: UserDefaults
    private var updates: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var isLocked: Bool {
        Self.isLocked(purchased: purchased, grandfathered: defaults.bool(forKey: Self.grandfatheredKey),
                      sellable: !products.isEmpty)
    }

    nonisolated static func isLocked(purchased: Bool, grandfathered: Bool, sellable: Bool) -> Bool {
        sellable && !purchased && !grandfathered
    }

    /// Decided once, the first time: an install with history predates Plus.
    func recordEligibility(hasHistory: Bool) {
        guard defaults.object(forKey: Self.grandfatheredKey) == nil else { return }
        defaults.set(hasHistory, forKey: Self.grandfatheredKey)
    }

    func start() async {
        if updates == nil {
            updates = Task { [weak self] in
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result { await transaction.finish() }
                    await self?.refreshEntitlement()
                }
            }
        }
        await refreshEntitlement()
        guard products.isEmpty else { return }
        products = ((try? await Product.products(for: Self.productIDs)) ?? []).sorted { $0.price < $1.price }
    }

    func refreshEntitlement() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
            }
        }
        purchased = active
    }

    func purchase(_ product: Product) async {
        message = nil
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refreshEntitlement()
            case .success(.unverified):
                message = String(localized: "Achat non vérifié.")
            case .pending:
                message = String(localized: "Achat en attente d’approbation.")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func restore() async {
        message = nil
        do { try await AppStore.sync() } catch { message = error.localizedDescription }
        await refreshEntitlement()
    }
}
