import Foundation
import AppCore
import AppServices
import FirebaseFunctions

/// Calls our Firebase Functions for unfurl / OCR / ASR. The Functions side
/// holds the OpenAI key; the iOS app never has it.
public final class LiveExtractionService: ExtractionService, @unchecked Sendable {
    private let functions: Functions

    public init(functions: Functions = Functions.functions()) {
        self.functions = functions
    }

    public func unfurl(_ url: URL) async throws -> UnfurlResult {
        let payload: [String: Any] = ["url": url.absoluteString]
        let dict = try await callDictionary("extractUnfurl", payload: payload)
        return UnfurlResult(
            title:        dict["title"]        as? String,
            description:  dict["description"]  as? String,
            thumbnailURL: (dict["thumbnailURL"] as? String).flatMap(URL.init(string:)),
            siteName:     dict["siteName"]     as? String,
            primaryText:  dict["primaryText"]  as? String
        )
    }

    public func ocr(_ imageData: Data) async throws -> String {
        let payload: [String: Any] = ["image": imageData.base64EncodedString()]
        let dict = try await callDictionary("extractOCR", payload: payload)
        return (dict["text"] as? String) ?? ""
    }

    public func transcribe(_ audioData: Data, mimeType: String) async throws -> String {
        let payload: [String: Any] = [
            "audio": audioData.base64EncodedString(),
            "mimeType": mimeType
        ]
        let dict = try await callDictionary("extractTranscribe", payload: payload)
        return (dict["text"] as? String) ?? ""
    }

    private func callDictionary(_ name: String, payload: [String: Any]) async throws -> [String: Any] {
        do {
            let result = try await functions.httpsCallable(name).call(payload)
            guard let dict = result.data as? [String: Any] else {
                throw DomainError.decoding("Functions \(name) returned non-object")
            }
            return dict
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }
}
