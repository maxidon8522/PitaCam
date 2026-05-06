import SwiftUI

struct AdBannerView: View {
    var body: some View {
        if AdMobConfiguration.isConfigured {
            AdMobBannerView()
        } else {
            MockAdBannerView()
        }
    }
}
