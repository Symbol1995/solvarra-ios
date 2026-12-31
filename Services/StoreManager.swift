import Foundation
import StoreKit

@MainActor
public final class StoreManager: ObservableObject {
    public static let removeAdsProductID = "solvarra_remove_ads_pro"

    @Published public private(set) var isPro: Bool = false
    @Published public private(set) var product: Product?
    @Published public private(set) var isBusy: Bool = false
    @Published public var statusMessage: String?

    private var updatesTask: Task<Void, Never>?

    public var displayPrice: String {
        product?.displayPrice ?? "€1.99"
    }

    public init() {
        updatesTask = Task { [weak self] in
            for await verification in Transaction.updates {
                guard let self else { return }
                if case .verified(let tx) = verification, tx.productID == Self.removeAdsProductID {
                    await self.refreshEntitlements()
                    await tx.finish()
                }
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    public func start() async {
        await loadProducts()
        await refreshEntitlements()
    }

    public func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.removeAdsProductID])
            product = products.first
        } catch {
            // Offline or StoreKit unavailable; keep fallback price label
        }
    }

    public func refreshEntitlements() async {
        var owned = false
        for await verification in Transaction.currentEntitlements {
            if case .verified(let tx) = verification,
               tx.productID == Self.removeAdsProductID,
               tx.revocationDate == nil {
                owned = true
            }
        }
        isPro = owned
    }

    public func purchaseRemoveAds() async {
        guard !isPro else { return }
        if product == nil { await loadProducts() }
        guard let product else {
            statusMessage = L10n.tr("billing_unavailable")
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let tx) = verification {
                    isPro = true
                    await tx.finish()
                    Haptics.success()
                }
            case .pending:
                statusMessage = L10n.tr("purchase_pending")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            statusMessage = L10n.tr("ios_purchase_failed")
        }
    }

    public func restorePurchases() async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isPro ? L10n.tr("ios_restore_done") : L10n.tr("ios_restore_none")
        } catch {
            statusMessage = L10n.tr("billing_unavailable")
        }
    }
}
