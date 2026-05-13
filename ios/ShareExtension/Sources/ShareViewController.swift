import UIKit
import Social
import UniformTypeIdentifiers

/// Share-sheet entry point. Handles URL, plain-text, and image inputs and
/// hands them off to the host app via the shared App Group.
///
/// We intentionally don't link Firebase here — the share extension has a
/// tight memory budget. Captures are written to a JSON queue in the App
/// Group; the host app drains and processes the queue on next launch.
final class ShareViewController: SLComposeServiceViewController {
    private let appGroupID = "group.com.scrollvault.app"

    override func isContentValid() -> Bool {
        true
    }

    override func didSelectPost() {
        guard let context = extensionContext else { return cleanup() }
        Task {
            for inputItem in context.inputItems.compactMap({ $0 as? NSExtensionItem }) {
                for provider in inputItem.attachments ?? [] {
                    await handle(provider: provider)
                }
            }
            cleanup()
        }
    }

    private func handle(provider: NSItemProvider) async {
        if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            if let url = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) as? URL {
                enqueue(.url(url, note: contentText))
                return
            }
        }
        if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            if let text = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) as? String {
                enqueue(.text(text, note: contentText))
                return
            }
        }
        if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
            if let url = try? await provider.loadItem(forTypeIdentifier: UTType.image.identifier, options: nil) as? URL,
               let data = try? Data(contentsOf: url) {
                enqueue(.image(base64: data.base64EncodedString(), note: contentText))
            }
        }
    }

    private func enqueue(_ payload: PendingCapture) {
        guard let defaults = UserDefaults(suiteName: appGroupID) else { return }
        var queue = (defaults.array(forKey: "pending") as? [[String: Any]]) ?? []
        queue.append(payload.dictionary)
        defaults.set(queue, forKey: "pending")
    }

    private func cleanup() {
        extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
    }
}

private enum PendingCapture {
    case url(URL, note: String?)
    case text(String, note: String?)
    case image(base64: String, note: String?)

    var dictionary: [String: Any] {
        switch self {
        case .url(let u, let n):
            return ["kind": "url", "url": u.absoluteString, "note": n ?? ""]
        case .text(let t, let n):
            return ["kind": "text", "text": t, "note": n ?? ""]
        case .image(let b, let n):
            return ["kind": "image", "imageBase64": b, "note": n ?? ""]
        }
    }
}
