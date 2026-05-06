import Combine
import Foundation
import StoreKit

enum PurchaseManagerError: Error, Equatable {
    case purchaseFailed
    case restoreFailed
}

@MainActor
protocol PurchaseManaging: AnyObject {
    var purchaseState: PurchaseState { get }
    var removeAdsLocalizedPrice: String? { get }
    var purchaseStatePublisher: AnyPublisher<PurchaseState, Never> { get }
    var localizedPricePublisher: AnyPublisher<String?, Never> { get }

    func loadProductsAndRefreshEntitlements() async
    func purchaseRemoveAds() async throws
    func restorePurchases() async throws
}

@MainActor
final class PurchaseManager: ObservableObject, PurchaseManaging {
    @Published private(set) var purchaseState: PurchaseState = .free
    @Published private(set) var removeAdsLocalizedPrice: String?

    private var removeAdsProduct: Product?
    private var transactionUpdatesTask: Task<Void, Never>?
    private let now: () -> Date

    var purchaseStatePublisher: AnyPublisher<PurchaseState, Never> {
        $purchaseState.eraseToAnyPublisher()
    }

    var localizedPricePublisher: AnyPublisher<String?, Never> {
        $removeAdsLocalizedPrice.eraseToAnyPublisher()
    }

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
        transactionUpdatesTask = listenForTransactionUpdates()
    }

    deinit {
        transactionUpdatesTask?.cancel()
    }

    func loadProductsAndRefreshEntitlements() async {
        await loadProducts()
        await refreshEntitlements()
    }

    func purchaseRemoveAds() async throws {
        guard let removeAdsProduct else {
            throw PurchaseManagerError.purchaseFailed
        }

        do {
            let result = try await removeAdsProduct.purchase()

            switch result {
            case .success(let verificationResult):
                let transaction = try verifiedTransaction(from: verificationResult)
                guard transaction.productID == StoreKitProductIDs.removeAds else {
                    throw PurchaseManagerError.purchaseFailed
                }

                applyVerifiedRemoveAds(transaction: transaction)
                await transaction.finish()

            case .userCancelled, .pending:
                return

            @unknown default:
                throw PurchaseManagerError.purchaseFailed
            }
        } catch let error as PurchaseManagerError {
            throw error
        } catch {
            throw PurchaseManagerError.purchaseFailed
        }
    }

    func restorePurchases() async throws {
        do {
            try await AppStore.sync()
            await refreshEntitlements()

            guard purchaseState.adsRemoved else {
                throw PurchaseManagerError.restoreFailed
            }
        } catch let error as PurchaseManagerError {
            throw error
        } catch {
            throw PurchaseManagerError.restoreFailed
        }
    }

    private func loadProducts() async {
        do {
            let products = try await Product.products(for: [StoreKitProductIDs.removeAds])
            let product = products.first {
                $0.id == StoreKitProductIDs.removeAds && $0.type == .nonConsumable
            }

            removeAdsProduct = product
            removeAdsLocalizedPrice = product?.displayPrice
        } catch {
            removeAdsProduct = nil
            removeAdsLocalizedPrice = nil
        }
    }

    private func refreshEntitlements() async {
        var removeAdsTransaction: Transaction?

        for await entitlement in Transaction.currentEntitlements {
            guard let transaction = try? verifiedTransaction(from: entitlement),
                  transaction.productID == StoreKitProductIDs.removeAds else {
                continue
            }

            removeAdsTransaction = transaction
            break
        }

        if let removeAdsTransaction {
            applyVerifiedRemoveAds(transaction: removeAdsTransaction)
        } else {
            purchaseState = .free
        }
    }

    private func listenForTransactionUpdates() -> Task<Void, Never> {
        Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                guard let transaction = try? self.verifiedTransaction(from: update),
                      transaction.productID == StoreKitProductIDs.removeAds else {
                    continue
                }

                self.applyVerifiedRemoveAds(transaction: transaction)
                await transaction.finish()
            }
        }
    }

    private func verifiedTransaction(
        from result: VerificationResult<Transaction>
    ) throws -> Transaction {
        switch result {
        case .verified(let transaction):
            return transaction
        case .unverified:
            throw PurchaseManagerError.purchaseFailed
        }
    }

    private func applyVerifiedRemoveAds(transaction: Transaction) {
        purchaseState = PurchaseState(
            adsRemoved: true,
            productId: StoreKitProductIDs.removeAds,
            purchasedAt: transaction.purchaseDate,
            lastVerifiedAt: now()
        )
    }
}
