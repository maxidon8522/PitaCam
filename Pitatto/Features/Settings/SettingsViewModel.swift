import Foundation
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published private(set) var settings: AppSettings
    @Published private(set) var purchaseState: PurchaseState
    @Published private(set) var removeAdsLocalizedPrice: String?
    @Published var purchaseErrorMessage: String?
    @Published private(set) var isPurchaseInProgress = false

    private let settingsStore: AppSettingsStore
    private let adProvider: any AdProvider
    private let purchaseManager: (any PurchaseManaging)?
    private let reviewPromptManager: (any ReviewPromptManaging)?
    private let now: () -> Date
    private var cancellables: Set<AnyCancellable> = []

    init(
        settingsStore: AppSettingsStore = AppSettingsStore(),
        purchaseState: PurchaseState = .free,
        removeAdsLocalizedPrice: String? = nil,
        adProvider: any AdProvider = MockAdProvider(),
        purchaseManager: (any PurchaseManaging)? = nil,
        reviewPromptManager: (any ReviewPromptManaging)? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.settingsStore = settingsStore
        self.settings = settingsStore.load()
        self.purchaseState = purchaseManager?.purchaseState ?? purchaseState
        self.removeAdsLocalizedPrice = purchaseManager?.removeAdsLocalizedPrice ?? removeAdsLocalizedPrice
        self.adProvider = adProvider
        self.purchaseManager = purchaseManager
        self.reviewPromptManager = reviewPromptManager
        self.now = now

        bindPurchaseManager()
    }

    var shouldShowAds: Bool {
        purchaseState.shouldShowAds && adProvider.isAdAvailable
    }

    var removeAdsSubtitle: String {
        removeAdsLocalizedPrice ?? "Price unavailable"
    }

    func setAutoCaptureEnabled(_ isEnabled: Bool) {
        update(\.autoCaptureEnabled, to: isEnabled)
    }

    func setSoundFeedbackEnabled(_ isEnabled: Bool) {
        update(\.soundFeedbackEnabled, to: isEnabled)
    }

    func setHapticFeedbackEnabled(_ isEnabled: Bool) {
        update(\.hapticFeedbackEnabled, to: isEnabled)
    }

    func setShowPitaScore(_ isEnabled: Bool) {
        update(\.showPitaScore, to: isEnabled)
    }

    func setShowPitaCamWatermark(_ isEnabled: Bool) {
        update(\.showPitaCamWatermark, to: isEnabled)
    }

    func setInvertHorizontalGuidance(_ isEnabled: Bool) {
        update(\.invertHorizontalGuidance, to: isEnabled)
    }

    func setInvertVerticalGuidance(_ isEnabled: Bool) {
        update(\.invertVerticalGuidance, to: isEnabled)
    }

    func loadPurchaseProducts() async {
        await purchaseManager?.loadProductsAndRefreshEntitlements()
    }

    func recordActiveUsage() {
        reviewPromptManager?.recordActiveUsage()
    }

    func handleSaveOrShareCompleted(score: Int?) {
        reviewPromptManager?.handleSaveOrShareCompleted(score: score)
    }

    func beginRemoveAdsPurchase() {
        guard !isPurchaseInProgress else { return }

        purchaseErrorMessage = nil
        isPurchaseInProgress = true

        Task { [weak self] in
            guard let self else { return }

            do {
                try await self.purchaseManager?.purchaseRemoveAds()
            } catch {
                self.purchaseErrorMessage = "Purchase could not be completed."
            }

            self.isPurchaseInProgress = false
        }
    }

    func restorePurchase() {
        guard !isPurchaseInProgress else { return }

        purchaseErrorMessage = nil
        isPurchaseInProgress = true

        Task { [weak self] in
            guard let self else { return }

            do {
                try await self.purchaseManager?.restorePurchases()
            } catch {
                self.purchaseErrorMessage = "No previous purchase found."
            }

            self.isPurchaseInProgress = false
        }
    }

    func updatePurchaseState(_ purchaseState: PurchaseState) {
        self.purchaseState = purchaseState
    }

    func ratePitaCam() {
        reviewPromptManager?.openAppStoreReviewPage()
    }

    private func update<Value: Equatable>(_ keyPath: WritableKeyPath<AppSettings, Value>, to value: Value) {
        guard settings[keyPath: keyPath] != value else { return }

        var nextSettings = settings
        nextSettings[keyPath: keyPath] = value
        nextSettings.updatedAt = now()
        settings = nextSettings
        settingsStore.save(nextSettings)
    }

    private func bindPurchaseManager() {
        guard let purchaseManager else { return }

        purchaseManager.purchaseStatePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] purchaseState in
                self?.purchaseState = purchaseState
            }
            .store(in: &cancellables)

        purchaseManager.localizedPricePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] localizedPrice in
                self?.removeAdsLocalizedPrice = localizedPrice
            }
            .store(in: &cancellables)
    }
}
