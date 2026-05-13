import Foundation
import AppCore

/// Top-level "save this thing" port. The capture flow describes what the
/// user wants to save; the implementation stitches together extraction,
/// embedding, and storage in the right order.
///
/// This is intentionally above `ItemRepository`: features call
/// `CaptureService.capture(...)`, not the repository directly, so the
/// pipeline (OCR → embed → save) lives in one place.
public protocol CaptureService: Sendable {
    /// Save a request. Returns the persisted item with `processing = .pending`
    /// so UI can show it immediately. The pipeline runs in the background
    /// and the same item flows to `ItemRepository.observeAll`.
    func capture(_ request: CaptureRequest, ownedBy userId: User.ID) async throws -> VaultItem
}

/// A user intent to save something. The implementation decides what
/// extraction is needed.
public enum CaptureRequest: Sendable {
    case url(URL, note: String?)
    case text(String, note: String?)
    case image(Data, note: String?)
    case audio(Data, mimeType: String, note: String?)

    public var inferredKind: ItemKind {
        switch self {
        case .url:   .link
        case .text:  .text
        case .image: .image
        case .audio: .audio
        }
    }
}
