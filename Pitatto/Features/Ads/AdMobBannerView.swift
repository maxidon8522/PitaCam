import GoogleMobileAds
import SwiftUI
import UIKit

struct AdMobBannerView: View {
    @State private var loadState: LoadState = .loading

    var body: some View {
        if loadState != .failed {
            AdMobBannerRepresentable(adUnitID: AdMobConfiguration.bannerAdUnitID) { state in
                loadState = state
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .opacity(loadState == .loaded ? 1 : 0)
            .accessibilityLabel("Ad")
        }
    }
}

extension AdMobBannerView {
    enum LoadState: Equatable {
        case loading
        case loaded
        case failed
    }
}

private struct AdMobBannerRepresentable: UIViewRepresentable {
    let adUnitID: String
    let loadStateChanged: (AdMobBannerView.LoadState) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(loadStateChanged: loadStateChanged)
    }

    func makeUIView(context: Context) -> BannerView {
        let bannerView = BannerView(adSize: AdSizeBanner)
        bannerView.adUnitID = adUnitID
        bannerView.delegate = context.coordinator
        bannerView.rootViewController = UIApplication.shared.pitaRootViewController
        bannerView.load(Request())
        return bannerView
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        uiView.rootViewController = UIApplication.shared.pitaRootViewController
    }

    final class Coordinator: NSObject, BannerViewDelegate {
        private let loadStateChanged: (AdMobBannerView.LoadState) -> Void

        init(loadStateChanged: @escaping (AdMobBannerView.LoadState) -> Void) {
            self.loadStateChanged = loadStateChanged
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            loadStateChanged(.loaded)
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            loadStateChanged(.failed)
        }
    }
}

private extension UIApplication {
    var pitaRootViewController: UIViewController? {
        connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
    }
}
