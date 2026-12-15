import Foundation
import Observation
import StoreKit

/// The optional supporter purchases. Everything in Cordon stays free; these only say thanks.
enum SupportProductID {
    static let tipSmall = "com.eldartutnjic.Cordon.tip.small"
    static let tipMedium = "com.eldartutnjic.Cordon.tip.medium"
    static let tipLarge = "com.eldartutnjic.Cordon.tip.large"
    /// Non-consumable. Its only effect is the thank-you line in Settings.
    static let supporter = "com.eldartutnjic.Cordon.supporter"

    /// Tips in display order, smallest first.
    static let tips = [tipSmall, tipMedium, tipLarge]
    static let all = tips + [supporter]
}

/// StoreKit 2 store for the tip jar. Loads the products, runs purchases, finishes transactions,
/// follows Transaction.updates from launch, and tracks whether the Supporter purchase is owned.
@MainActor
@Observable
final class SupportStore {
    enum LoadState: Equatable {
        case idle, loading, loaded, unavailable
    }

    /// A short inline message on the Support screen. Never an alert.
    enum Notice: Equatable {
        case thanked
        case pending
        case failed
        case restored
        case nothingToRestore
        case restoreFailed
    }

    private(set) var products: [String: Product] = [:]
    private(set) var loadState: LoadState = .idle
    /// True while the Supporter non-consumable is owned and not refunded.
    private(set) var isSupporter = false
    /// The product being bought right now, so its row can show progress.
    private(set) var purchasingID: String?
    private(set) var isRestoring = false
    var notice: Notice?

    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    /// Starts listening for transactions approved elsewhere (Ask to Buy, other devices, refunds).
    func startListening() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                await self?.handle(update)
            }
        }
    }

    /// Called at launch: finish anything left over, read the Supporter entitlement, load products.
    func start() async {
        startListening()
        for await unfinished in Transaction.unfinished {
            await handle(unfinished)
        }
        await refreshEntitlements()
        await loadProducts()
    }

    var tips: [Product] {
        SupportProductID.tips.compactMap { products[$0] }
    }

    var supporter: Product? {
        products[SupportProductID.supporter]
    }

    func loadProducts() async {
        if products.isEmpty { loadState = .loading }
        do {
            let loaded = try await Product.products(for: SupportProductID.all)
            products = Dictionary(uniqueKeysWithValues: loaded.map { ($0.id, $0) })
            loadState = loaded.isEmpty ? .unavailable : .loaded
        } catch {
            loadState = products.isEmpty ? .unavailable : .loaded
        }
    }

    func purchase(_ product: Product) async {
        guard purchasingID == nil else { return }
        purchasingID = product.id
        notice = nil
        defer { purchasingID = nil }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    notice = .failed
                    return
                }
                await transaction.finish()
                await refreshEntitlements()
                if transaction.revocationDate == nil {
                    notice = .thanked
                }
            case .pending:
                notice = .pending
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch StoreKitError.userCancelled {
            // Closing the payment sheet is not an error.
        } catch {
            notice = .failed
        }
    }

    /// Restore Purchases: asks the App Store to sync, then re-reads the Supporter entitlement.
    func restore() async {
        guard !isRestoring else { return }
        isRestoring = true
        notice = nil
        defer { isRestoring = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            notice = isSupporter ? .restored : .nothingToRestore
        } catch StoreKitError.userCancelled {
            // Closing the sign-in sheet is not an error.
        } catch {
            notice = .restoreFailed
        }
    }

    func refreshEntitlements() async {
        var owned = false
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement else { continue }
            if transaction.productID == SupportProductID.supporter, transaction.revocationDate == nil {
                owned = true
            }
        }
        if owned != isSupporter {
            isSupporter = owned
        }
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        await transaction.finish()
        await refreshEntitlements()
    }
}
