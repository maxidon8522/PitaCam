import Foundation
import Combine
import Testing
@testable import PitaCam

@MainActor
struct SettingsViewModelTests {
    @Test func toggleUpdatesSettingsStore() throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.toggleUpdatesSettingsStore"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.toggleUpdatesSettingsStore")
        let store = AppSettingsStore(defaults: defaults)
        let viewModel = SettingsViewModel(
            settingsStore: store,
            now: { Date(timeIntervalSince1970: 100) }
        )

        viewModel.setShowPitaScore(false)
        viewModel.setShowPitaCamWatermark(false)
        viewModel.setSoundFeedbackEnabled(false)
        viewModel.setHapticFeedbackEnabled(false)
        viewModel.setInvertHorizontalGuidance(true)
        viewModel.setInvertVerticalGuidance(true)
        viewModel.setAutoCaptureEnabled(false)

        let savedSettings = store.load()
        #expect(savedSettings.showPitaScore == false)
        #expect(savedSettings.showPitaCamWatermark == false)
        #expect(savedSettings.soundFeedbackEnabled == false)
        #expect(savedSettings.hapticFeedbackEnabled == false)
        #expect(savedSettings.invertHorizontalGuidance == true)
        #expect(savedSettings.invertVerticalGuidance == true)
        #expect(savedSettings.autoCaptureEnabled == false)
        #expect(savedSettings.updatedAt == Date(timeIntervalSince1970: 100))
    }

    @Test func paidStateOnlyControlsAdVisibility() throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.paidStateOnlyControlsAdVisibility"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.paidStateOnlyControlsAdVisibility")
        let store = AppSettingsStore(defaults: defaults)
        let freeViewModel = SettingsViewModel(settingsStore: store, purchaseState: .free)
        let paidViewModel = SettingsViewModel(
            settingsStore: store,
            purchaseState: PurchaseState(
                adsRemoved: true,
                productId: PurchaseState.removeAdsProductID,
                purchasedAt: Date(timeIntervalSince1970: 10),
                lastVerifiedAt: Date(timeIntervalSince1970: 20)
            )
        )

        #expect(freeViewModel.shouldShowAds == true)
        #expect(paidViewModel.shouldShowAds == false)
        #expect(freeViewModel.settings == paidViewModel.settings)
    }

    @Test func missingAdProviderConfigurationHidesAdPlaceholderWithoutChangingSettings() throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.missingAdProviderConfiguration"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.missingAdProviderConfiguration")
        let store = AppSettingsStore(defaults: defaults)
        let viewModel = SettingsViewModel(
            settingsStore: store,
            purchaseState: .free,
            adProvider: MockAdProvider(isAdAvailable: false)
        )

        #expect(viewModel.shouldShowAds == false)
        #expect(viewModel.settings == AppSettings.default)
    }

    @Test func paidStateUpdateHidesAdsWithoutChangingSettings() throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.paidStateUpdate"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.paidStateUpdate")
        let store = AppSettingsStore(defaults: defaults)
        let viewModel = SettingsViewModel(settingsStore: store, purchaseState: .free)
        let originalSettings = viewModel.settings

        #expect(viewModel.shouldShowAds)

        viewModel.updatePurchaseState(PurchaseState(
            adsRemoved: true,
            productId: PurchaseState.removeAdsProductID,
            purchasedAt: Date(timeIntervalSince1970: 10),
            lastVerifiedAt: Date(timeIntervalSince1970: 20)
        ))

        #expect(viewModel.shouldShowAds == false)
        #expect(viewModel.settings == originalSettings)
    }

    @Test func removeAdsSubtitleReturnsPriceUnavailableWhenPriceIsMissing() throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.removeAdsSubtitleMissing"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.removeAdsSubtitleMissing")
        let viewModel = SettingsViewModel(settingsStore: AppSettingsStore(defaults: defaults))

        #expect(viewModel.removeAdsSubtitle == "Price unavailable")
    }

    @Test func removeAdsSubtitleReturnsLocalizedPriceWhenAvailable() throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.removeAdsSubtitleAvailable"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.removeAdsSubtitleAvailable")
        let viewModel = SettingsViewModel(
            settingsStore: AppSettingsStore(defaults: defaults),
            removeAdsLocalizedPrice: "¥800"
        )

        #expect(viewModel.removeAdsSubtitle == "¥800")
    }

    @Test func loadPurchaseProductsUpdatesLocalizedPriceFromPurchaseManager() async throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.purchaseManagerPrice"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.purchaseManagerPrice")
        let purchaseManager = FakePurchaseManager(removeAdsLocalizedPrice: nil)
        let viewModel = SettingsViewModel(
            settingsStore: AppSettingsStore(defaults: defaults),
            purchaseManager: purchaseManager
        )

        purchaseManager.loadedLocalizedPrice = "$4.99"
        await viewModel.loadPurchaseProducts()

        #expect(viewModel.removeAdsSubtitle == "$4.99")
    }

    @Test func successfulRemoveAdsPurchaseHidesAdsWithoutChangingSettings() async throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.purchaseSuccess"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.purchaseSuccess")
        let purchaseManager = FakePurchaseManager(removeAdsLocalizedPrice: "$4.99")
        let viewModel = SettingsViewModel(
            settingsStore: AppSettingsStore(defaults: defaults),
            purchaseManager: purchaseManager
        )
        let originalSettings = viewModel.settings

        viewModel.beginRemoveAdsPurchase()
        try await Task.sleep(nanoseconds: 20_000_000)

        #expect(viewModel.shouldShowAds == false)
        #expect(viewModel.purchaseErrorMessage == nil)
        #expect(viewModel.settings == originalSettings)
    }

    @Test func failedRemoveAdsPurchaseShowsSpecifiedError() async throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.purchaseFailure"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.purchaseFailure")
        let purchaseManager = FakePurchaseManager(removeAdsLocalizedPrice: "$4.99")
        purchaseManager.purchaseError = PurchaseManagerError.purchaseFailed
        let viewModel = SettingsViewModel(
            settingsStore: AppSettingsStore(defaults: defaults),
            purchaseManager: purchaseManager
        )

        viewModel.beginRemoveAdsPurchase()
        try await Task.sleep(nanoseconds: 20_000_000)

        #expect(viewModel.purchaseErrorMessage == "Purchase could not be completed.")
        #expect(viewModel.shouldShowAds == true)
    }

    @Test func failedRestoreShowsSpecifiedError() async throws {
        let defaults = try #require(UserDefaults(suiteName: "SettingsViewModelTests.restoreFailure"))
        defaults.removePersistentDomain(forName: "SettingsViewModelTests.restoreFailure")
        let purchaseManager = FakePurchaseManager(removeAdsLocalizedPrice: "$4.99")
        purchaseManager.restoreError = PurchaseManagerError.restoreFailed
        let viewModel = SettingsViewModel(
            settingsStore: AppSettingsStore(defaults: defaults),
            purchaseManager: purchaseManager
        )

        viewModel.restorePurchase()
        try await Task.sleep(nanoseconds: 20_000_000)

        #expect(viewModel.purchaseErrorMessage == "No previous purchase found.")
        #expect(viewModel.shouldShowAds == true)
    }
}

@MainActor
private final class FakePurchaseManager: PurchaseManaging {
    var purchaseState: PurchaseState
    var removeAdsLocalizedPrice: String?
    var loadedLocalizedPrice: String?
    var purchaseError: Error?
    var restoreError: Error?

    private let purchaseStateSubject: CurrentValueSubject<PurchaseState, Never>
    private let localizedPriceSubject: CurrentValueSubject<String?, Never>

    var purchaseStatePublisher: AnyPublisher<PurchaseState, Never> {
        purchaseStateSubject.eraseToAnyPublisher()
    }

    var localizedPricePublisher: AnyPublisher<String?, Never> {
        localizedPriceSubject.eraseToAnyPublisher()
    }

    init(
        purchaseState: PurchaseState = .free,
        removeAdsLocalizedPrice: String?
    ) {
        self.purchaseState = purchaseState
        self.removeAdsLocalizedPrice = removeAdsLocalizedPrice
        self.purchaseStateSubject = CurrentValueSubject(purchaseState)
        self.localizedPriceSubject = CurrentValueSubject(removeAdsLocalizedPrice)
    }

    func loadProductsAndRefreshEntitlements() async {
        if let loadedLocalizedPrice {
            removeAdsLocalizedPrice = loadedLocalizedPrice
            localizedPriceSubject.send(loadedLocalizedPrice)
        }
    }

    func purchaseRemoveAds() async throws {
        if let purchaseError {
            throw purchaseError
        }

        let paidState = PurchaseState(
            adsRemoved: true,
            productId: StoreKitProductIDs.removeAds,
            purchasedAt: Date(timeIntervalSince1970: 10),
            lastVerifiedAt: Date(timeIntervalSince1970: 20)
        )
        purchaseState = paidState
        purchaseStateSubject.send(paidState)
    }

    func restorePurchases() async throws {
        if let restoreError {
            throw restoreError
        }

        try await purchaseRemoveAds()
    }
}
