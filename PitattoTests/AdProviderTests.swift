import Foundation
import Testing
@testable import PitaCam

@MainActor
struct AdProviderTests {
    @Test func googleAdMobProviderIsAvailableWhenConfigured() {
        let provider = GoogleAdMobProvider()

        #expect(provider.isAdAvailable == true)
    }

    @Test func configuredGoogleProviderDoesNotOverridePaidAdRemoval() throws {
        let defaults = try #require(UserDefaults(suiteName: "AdProviderTests.paidAdRemoval"))
        defaults.removePersistentDomain(forName: "AdProviderTests.paidAdRemoval")
        let viewModel = SettingsViewModel(
            settingsStore: AppSettingsStore(defaults: defaults),
            purchaseState: PurchaseState(
                adsRemoved: true,
                productId: PurchaseState.removeAdsProductID,
                purchasedAt: nil,
                lastVerifiedAt: nil
            ),
            adProvider: GoogleAdMobProvider()
        )

        #expect(viewModel.shouldShowAds == false)
    }
}
