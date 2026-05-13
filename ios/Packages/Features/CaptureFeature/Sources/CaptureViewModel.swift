#if canImport(SwiftUI)
import Foundation
import Observation
import AppCore
import AppServices

@MainActor
@Observable
public final class CaptureViewModel {
    public enum Mode: Hashable, CaseIterable, Sendable {
        case url
        case text
        case image
        case voice

        public var title: String {
            switch self {
            case .url: "Link"
            case .text: "Note"
            case .image: "Image"
            case .voice: "Voice"
            }
        }

        public var icon: String {
            switch self {
            case .url: "link"
            case .text: "text.alignleft"
            case .image: "photo"
            case .voice: "mic"
            }
        }
    }

    public var mode: Mode = .url
    public var urlText: String = ""
    public var bodyText: String = ""
    public var note: String = ""
    public var lastError: DomainError?
    public private(set) var isSaving = false

    private let userId: User.ID
    private let capture: any CaptureService
    private let analytics: any AnalyticsService

    public init(
        userId: User.ID,
        capture: any CaptureService,
        analytics: any AnalyticsService
    ) {
        self.userId = userId
        self.capture = capture
        self.analytics = analytics
    }

    public var canSave: Bool {
        switch mode {
        case .url:
            return Validators.url(urlText).isSuccess
        case .text:
            return !bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .image, .voice:
            // Image / voice flows are owned by the host (PHPicker / AVAudioRecorder).
            // The view model just receives the bytes via `captureBytes(...)`.
            return false
        }
    }

    public func save() async -> Bool {
        let request: CaptureRequest
        switch mode {
        case .url:
            switch Validators.url(urlText) {
            case .success(let url):
                request = .url(url, note: noteOrNil)
            case .failure(let error):
                lastError = error
                return false
            }
        case .text:
            request = .text(bodyText, note: noteOrNil)
        case .image, .voice:
            return false
        }

        isSaving = true
        defer { isSaving = false }
        do {
            let item = try await capture.capture(request, ownedBy: userId)
            analytics.track(.itemCaptured(kind: item.kind, source: item.source))
            return true
        } catch let domain as DomainError {
            lastError = domain
            analytics.track(.itemCaptureFailed(reason: String(describing: domain)))
            return false
        } catch {
            lastError = .unknown(error.localizedDescription)
            return false
        }
    }

    /// Called by the host with raw bytes from PHPicker or the audio recorder.
    public func captureBytes(_ data: Data, mimeType: String? = nil) async -> Bool {
        let request: CaptureRequest
        switch mode {
        case .image:
            request = .image(data, note: noteOrNil)
        case .voice:
            request = .audio(data, mimeType: mimeType ?? "audio/m4a", note: noteOrNil)
        case .url, .text:
            return false
        }
        isSaving = true
        defer { isSaving = false }
        do {
            let item = try await capture.capture(request, ownedBy: userId)
            analytics.track(.itemCaptured(kind: item.kind, source: item.source))
            return true
        } catch let domain as DomainError {
            lastError = domain
            return false
        } catch {
            lastError = .unknown(error.localizedDescription)
            return false
        }
    }

    private var noteOrNil: String? {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

private extension Result {
    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }
}
#endif
