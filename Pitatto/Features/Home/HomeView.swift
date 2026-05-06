import SwiftUI

struct HomeView: View {
    @ObservedObject var settingsViewModel: SettingsViewModel

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 10) {
                Text("PitaCam")
                    .font(.largeTitle)
                    .fontWeight(.semibold)
            }

            NavigationLink {
                CameraView(settingsViewModel: settingsViewModel)
            } label: {
                Label("Camera", systemImage: "camera")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityLabel("Open camera")

            NavigationLink {
                SettingsView(viewModel: settingsViewModel)
            } label: {
                Label("Settings", systemImage: "gearshape")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityLabel("Open settings")

            Spacer()
        }
        .padding(24)
        .navigationTitle("PitaCam")
    }
}
