import Foundation

protocol AdProvider {
    var isAdAvailable: Bool { get }
}

enum AdMobConfiguration {
    // Google official test IDs. Replace these with PitaCam production IDs before release.
    static let appID = "ca-app-pub-3940256099942544~1458002511"
    static let bannerAdUnitID = "ca-app-pub-3940256099942544/2435281174"

    static var isConfigured: Bool {
        !appID.isEmpty && !bannerAdUnitID.isEmpty
    }
}

struct MockAdProvider: AdProvider {
    var isAdAvailable: Bool

    init(isAdAvailable: Bool = true) {
        self.isAdAvailable = isAdAvailable
    }
}

struct GoogleAdMobProvider: AdProvider {
    var isAdAvailable: Bool {
        AdMobConfiguration.isConfigured
    }
}
