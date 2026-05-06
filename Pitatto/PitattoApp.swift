import SwiftUI

@main
struct PitattoApp: App {
    init() {
        AdMobService.startIfConfigured()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
