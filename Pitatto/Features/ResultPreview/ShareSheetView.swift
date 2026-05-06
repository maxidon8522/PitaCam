import SwiftUI
import UIKit

struct ShareSheetView: UIViewControllerRepresentable {
    let image: UIImage
    var completion: (Bool) -> Void = { _ in }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let viewController = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        viewController.completionWithItemsHandler = { _, completed, _, _ in
            completion(completed)
        }
        return viewController
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
