import Foundation
import Testing
@testable import PitaCam

struct PurchaseStateTests {
    @Test func freeStateShowsAds() {
        let state = PurchaseState.free

        #expect(state.productId == "com.pitacam.remove_ads")
        #expect(state.shouldShowAds)
    }

    @Test func paidStateOnlyRemovesAds() {
        let state = PurchaseState(
            adsRemoved: true,
            productId: PurchaseState.removeAdsProductID,
            purchasedAt: Date(timeIntervalSince1970: 10),
            lastVerifiedAt: Date(timeIntervalSince1970: 20)
        )

        #expect(!state.shouldShowAds)
        #expect(state.adsRemoved)
    }
}
