import Foundation
import GoogleMobileAds

enum AdMobService {
    private static var hasStarted = false

    @MainActor
    static func startIfConfigured() {
        guard AdMobConfiguration.isConfigured, !hasStarted else { return }

        hasStarted = true
        MobileAds.shared.start()
    }
}
