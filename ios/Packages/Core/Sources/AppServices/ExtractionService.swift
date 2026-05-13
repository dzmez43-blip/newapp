import Foundation
import AppCore

/// Pulls plain text out of opaque content (URLs, images, audio) so the
/// search layer can embed it. Each method is independently callable so the
/// pipeline can fall back gracefully.
public protocol ExtractionService: Sendable {
    /// Unfurl a URL. Tries oEmbed → meta tags → readability extraction →
    /// raw HTML title. Returns whatever it could find.
    func unfurl(_ url: URL) async throws -> UnfurlResult

    /// OCR an image.
    func ocr(_ imageData: Data) async throws -> String

    /// Transcribe an audio blob. `mimeType` may be `audio/m4a`, `audio/wav`, …
    func transcribe(_ audioData: Data, mimeType: String) async throws -> String
}

public struct UnfurlResult: Hashable, Sendable, Codable {
    public var title: String?
    public var description: String?
    public var thumbnailURL: URL?
    public var siteName: String?
    public var primaryText: String?

    public init(
        title: String? = nil,
        description: String? = nil,
        thumbnailURL: URL? = nil,
        siteName: String? = nil,
        primaryText: String? = nil
    ) {
        self.title = title
        self.description = description
        self.thumbnailURL = thumbnailURL
        self.siteName = siteName
        self.primaryText = primaryText
    }

    /// Best concatenation for embedding.
    public var combinedText: String {
        [title, description, primaryText, siteName]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }
}
