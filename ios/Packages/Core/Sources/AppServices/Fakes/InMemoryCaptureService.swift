import Foundation
import AppCore

/// Wires together repository + extraction + search so a test can call
/// `capture(...)` and watch a fully-processed item show up in `observeAll`.
public final class InMemoryCaptureService: CaptureService, @unchecked Sendable {
    private let items: any ItemRepository
    private let extraction: any ExtractionService
    private let search: any SearchService
    private let storage: any StorageService

    public init(
        items: any ItemRepository,
        extraction: any ExtractionService,
        search: any SearchService,
        storage: any StorageService
    ) {
        self.items = items
        self.extraction = extraction
        self.search = search
        self.storage = storage
    }

    public func capture(_ request: CaptureRequest, ownedBy userId: User.ID) async throws -> VaultItem {
        // Step 1: persist a pending placeholder so the UI is responsive.
        var item = try await initialItem(for: request, ownedBy: userId)
        item.processing = .pending
        try await items.upsert(item)

        // Step 2: extraction (sync in the fake; real one would Task.detached).
        item.processing = .extracting
        switch request {
        case .url(let url, _):
            let unfurled = try await extraction.unfurl(url)
            item.title = unfurled.title ?? item.title
            item.extractedText = unfurled.combinedText
        case .text(let text, _):
            item.extractedText = text
        case .image(let data, _):
            let path = try await storage.upload(data, suggestedPath: "images/\(item.id.raw).jpg", mimeType: "image/jpeg", ownedBy: userId)
            item.storagePath = path
            item.extractedText = try await extraction.ocr(data)
        case .audio(let data, let mime, _):
            let path = try await storage.upload(data, suggestedPath: "audio/\(item.id.raw)", mimeType: mime, ownedBy: userId)
            item.storagePath = path
            item.extractedText = try await extraction.transcribe(data, mimeType: mime)
        }

        // Step 3: index for search.
        item.processing = .embedding
        try await items.upsert(item)
        try await search.index(item)

        // Step 4: ready.
        item.processing = .ready
        try await items.upsert(item)
        return item
    }

    private func initialItem(for request: CaptureRequest, ownedBy userId: User.ID) async throws -> VaultItem {
        switch request {
        case .url(let url, let note):
            return VaultItem(
                ownerId: userId,
                kind: .link,
                source: ItemSource.detect(from: url),
                title: nil,
                note: note,
                sourceURL: url
            )
        case .text(let text, let note):
            return VaultItem(
                ownerId: userId,
                kind: .text,
                source: .manual,
                title: nil,
                note: note,
                extractedText: text
            )
        case .image(_, let note):
            return VaultItem(ownerId: userId, kind: .image, source: .shareSheet, note: note)
        case .audio(_, _, let note):
            return VaultItem(ownerId: userId, kind: .audio, source: .voice, note: note)
        }
    }
}
