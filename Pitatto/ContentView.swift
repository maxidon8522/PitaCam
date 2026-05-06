import SwiftUI

struct ContentView: View {
    @StateObject private var settingsViewModel: SettingsViewModel

    init() {
        let purchaseManager = PurchaseManager()
        let reviewPromptManager = ReviewPromptManager()
        _settingsViewModel = StateObject(wrappedValue: SettingsViewModel(
            adProvider: GoogleAdMobProvider(),
            purchaseManager: purchaseManager,
            reviewPromptManager: reviewPromptManager
        ))
    }

    var body: some View {
        NavigationStack {
            CameraView(settingsViewModel: settingsViewModel)
        }
        .task {
            settingsViewModel.recordActiveUsage()
        }
    }
}
