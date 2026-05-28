import Foundation
import StoreKit

@MainActor
final class PurchaseService {
    static let shared = PurchaseService()
    static let productID = "niannian.lifetime"

    private(set) var product: Product?

    private init() {}

    func loadProduct() async {
        do {
            let products = try await Product.products(for: [Self.productID])
            self.product = products.first
        } catch {
            // 失败保持 nil；UI 显示"暂无价格"
        }
    }

    /// Returns true on successful verified purchase.
    func purchase() async -> Bool {
        guard let product = product else { return false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    Entitlements.shared.setUnlocked(true)
                    await transaction.finish()
                    return true
                }
                return false
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            return false
        }
    }

    /// Restore from existing transactions on startup or via user "Restore" tap.
    func restore() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productID {
                Entitlements.shared.setUnlocked(true)
            }
        }
    }

    /// Long-lived task to observe Transaction.updates (e.g., after Family Sharing share, refund).
    func observeUpdates() async {
        for await result in Transaction.updates {
            if case .verified(let t) = result, t.productID == Self.productID {
                Entitlements.shared.setUnlocked(true)
                await t.finish()
            }
        }
    }
}
