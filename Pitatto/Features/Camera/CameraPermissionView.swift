import SwiftUI

struct CameraPermissionView: View {
    let state: CameraPermissionState
    let requestAccess: () -> Void
    let openSettings: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "camera")
                .font(.system(size: 48, weight: .medium))
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                Text("Camera Access Needed")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("PitaCam needs camera access to detect faces and take photos.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }

            if state == .notDetermined {
                Button("Continue", action: requestAccess)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            } else {
                Button("Open Settings", action: openSettings)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }

            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
