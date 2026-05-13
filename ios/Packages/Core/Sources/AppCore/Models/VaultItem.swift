import Foundation

/// The central domain entity. A VaultItem is anything the user has saved.
///
/// This struct is intentionally framework-agnostic. It is constructed by
/// repositories and consumed by view models. Persistence (`@Model`) and
/// network DTOs are separate types that map to and from this.
public struct VaultItem: Hashable, Sendable, Codable, Identifiable {
    public typealias ID = Identifier<VaultItem>

    public var id: ID
    public var ownerId: User.ID
    public var kind: ItemKind
    public var source: ItemSource

    /// User-visible title. Falls back to a derived title if absent.
    public var title: String?

    /// Free-form note the user typed.
    public var note: String?

    /// Original URL when the item came from the web.
    public var sourceURL: URL?

    /// Storage path for any binary blob (image, audio).
    public var storagePath: String?

    /// Text extracted by OCR / ASR / unfurl. Indexed for search.
    public var extractedText: String?

    public var tags: Set<Tag.ID>
    public var collections: Set<Collection.ID>

    public var createdAt: Date
    public var updatedAt: Date

    /// Soft-delete tombstone. `nil` means alive.
    public var deletedAt: Date?

    /// Pipeline status — was this fully processed (extraction + embedding)?
    public var processing: ProcessingState

    public init(
        id: ID = .generate(),
        ownerId: User.ID,
        kind: ItemKind,
        source: ItemSource = .manual,
        title: String? = nil,
        note: String? = nil,
        sourceURL: URL? = nil,
        storagePath: String? = nil,
        extractedText: String? = nil,
        tags: Set<Tag.ID> = [],
        collections: Set<Collection.ID> = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        deletedAt: Date? = nil,
        processing: ProcessingState = .pending
    ) {
        self.id = id
        self.ownerId = ownerId
        self.kind = kind
        self.source = source
        self.title = title
        self.note = note
        self.sourceURL = sourceURL
        self.storagePath = storagePath
        self.extractedText = extractedText
        self.tags = tags
        self.collections = collections
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
        self.processing = processing
    }

    /// A user-facing title that always returns something non-empty.
    public var displayTitle: String {
        if let title, !title.isEmpty { return title }
        if let host = sourceURL?.host { return host }
        if let extractedText, !extractedText.isEmpty {
            return String(extractedText.prefix(64))
        }
        return kind.defaultTitle
    }

    /// Concatenation of every field a search index should look at.
    public var searchableText: String {
        [title, note, extractedText, sourceURL?.absoluteString]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }
}

public enum ItemKind: String, Hashable, Sendable, Codable, CaseIterable {
    case link
    case image
    case video
    case text
    case audio

    public var defaultTitle: String {
        switch self {
        case .link:  "Link"
        case .image: "Image"
        case .video: "Video"
        case .text:  "Note"
        case .audio: "Voice memo"
        }
    }
}

public enum ItemSource: String, Hashable, Sendable, Codable, CaseIterable {
    case tiktok
    case instagram
    case twitter
    case youtube
    case reddit
    case web
    case manual
    case shareSheet
    case voice

    /// Best-effort detection from a URL host.
    public static func detect(from url: URL?) -> ItemSource {
        guard let host = url?.host?.lowercased() else { return .manual }
        if host.contains("tiktok") { return .tiktok }
        if host.contains("instagram") { return .instagram }
        if host.contains("twitter") || host.contains("x.com") { return .twitter }
        if host.contains("youtube") || host.contains("youtu.be") { return .youtube }
        if host.contains("reddit") { return .reddit }
        return .web
    }
}

public enum ProcessingState: String, Hashable, Sendable, Codable {
    case pending      // newly created, nothing processed
    case extracting   // OCR/ASR/unfurl in flight
    case embedding    // text extracted, vectors building
    case ready        // fully processed and searchable
    case failed       // gave up; user can retry
}
