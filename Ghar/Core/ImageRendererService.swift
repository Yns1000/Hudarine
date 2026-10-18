import SwiftUI

struct ImageRendererService {
    static let appStoreURL = ""

    static var shareMessage: String {
        var text = String(localized: "Shared from Ghar غار, your prayer companion.", bundle: LanguageManager.bundle)
        if !appStoreURL.isEmpty {
            text += "\n" + appStoreURL
        }
        return text
    }

    @MainActor
    static func shareBranded(image: UIImage) {
        share(items: [image, shareMessage])
    }

    @MainActor
    static func render<V: View>(_ view: V) -> UIImage? {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    @MainActor
    static func share(items: [Any]) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first?.rootViewController else { return }

        let activityVC = UIActivityViewController(activityItems: items, applicationActivities: nil)

        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = root.view
            popover.sourceRect = CGRect(x: root.view.bounds.midX, y: root.view.bounds.midY, width: 0, height: 0)
        }

        root.present(activityVC, animated: true)
    }
}
