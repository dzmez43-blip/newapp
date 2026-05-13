import Foundation
import AppCore

public final class InMemoryExtractionService: ExtractionService, @unchecked Sendable {
    public init() {}

    public func unfurl(_ url: URL) async throws -> UnfurlResult {
        UnfurlResult(
            title: url.host?.replacingOccurrences(of: "www.", with: "") ?? "Link",
            description: "Saved from \(url.host ?? "the web")",
            thumbnailURL: nil,
            siteName: url.host,
            primaryText: url.absoluteString
        )
    }

    public func ocr(_ imageData: Data) async throws -> String {
        "(\(imageData.count) bytes of image)"
    }

    public func transcribe(_ audioData: Data, mimeType: String) async throws -> String {
        "(\(audioData.count) bytes of \(mimeType))"
    }
}
