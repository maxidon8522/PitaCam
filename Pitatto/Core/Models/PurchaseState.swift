import Foundation

struct PurchaseState: Equatable {
    static let removeAdsProductID = StoreKitProductIDs.removeAds

    var adsRemoved: Bool
    var productId: String
    var purchasedAt: Date?
    var lastVerifiedAt: Date?

    static let free = PurchaseState(
        adsRemoved: false,
        productId: removeAdsProductID,
        purchasedAt: nil,
        lastVerifiedAt: nil
    )

    var shouldShowAds: Bool {
        !adsRemoved
    }
}
