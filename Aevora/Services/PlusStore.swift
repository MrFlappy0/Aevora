import Foundation
import Observation
import StoreKit

/// Aevora Plus entitlement. Nothing is ever locked unless the store can actually sell it,
/// and people who already used Aevora keep every feature they had.
@MainActor @Observable
final class PlusStore {
    static let shared = PlusStore(defaults: PlanStore.appDefaults)
    static let lifetimeID = "com.theonoel.Aevora.plus.lifetime"
    // Older transactions remain eligible. Only the lifetime unlock is offered for sale.
    static let productIDs = [
        "com.theonoel.Aevora.plus.monthly",
        "com.theonoel.Aevora.plus.yearly",
        lifetimeID
    ]
    static let grandfatheredKey = "plus.grandfathered.v1"

    private(set) var products: [Product] = []
    private(set) var purchased = false
    private(set) var grandfathered: Bool
    private(set) var loading = false
    private(set) var processing = false
    var unlocked: Bool { purchased || grandfathered }
    private(set) var message: String?
    private let defaults: UserDefaults
    private var updates: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        grandfathered = defaults.bool(forKey: Self.grandfatheredKey)
    }

    var isLocked: Bool {
        Self.isLocked(purchased: purchased, grandfathered: grandfathered,
                      sellable: !products.isEmpty)
    }

    nonisolated static func isLocked(purchased: Bool, grandfathered: Bool, sellable: Bool) -> Bool {
        sellable && !purchased && !grandfathered
    }

    /// Decided once, the first time: an install with history predates Plus.
    func recordEligibility(hasHistory: Bool) {
        guard defaults.object(forKey: Self.grandfatheredKey) == nil else { return }
        grandfathered = hasHistory
        defaults.set(hasHistory, forKey: Self.grandfatheredKey)
    }

    func start() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        if updates == nil {
            updates = Task { [weak self] in
                for await result in Transaction.updates {
                    guard case .verified(let transaction) = result,
                          Self.productIDs.contains(transaction.productID) else { continue }
                    await self?.refreshEntitlement()
                    await transaction.finish()
                }
            }
        }
        await refreshEntitlement()
        guard products.isEmpty else { return }
        products = ((try? await Product.products(for: [Self.lifetimeID])) ?? []).filter {
            $0.id == Self.lifetimeID && $0.type == .nonConsumable
        }
    }

    func refreshEntitlement() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil, !transaction.isUpgraded {
                active = true
            }
        }
        purchased = active
    }

    func purchase(_ product: Product) async {
        guard !processing, !loading, !unlocked, product.id == Self.lifetimeID,
              products.contains(where: { $0.id == product.id }) else { return }
        processing = true
        defer { processing = false }
        message = nil
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                guard transaction.productID == Self.lifetimeID else { return }
                await refreshEntitlement()
                await transaction.finish()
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
        guard !processing, !loading else { return }
        processing = true
        defer { processing = false }
        message = nil
        do {
            try await AppStore.sync()
            await refreshEntitlement()
            if !unlocked { message = String(localized: "Aucun achat à restaurer.") }
        } catch { message = error.localizedDescription }
    }
}
