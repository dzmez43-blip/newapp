import Foundation

/// Pure validation helpers. No I/O. Each returns either the cleaned value
/// or a `DomainError.validation`.
public enum Validators {
    /// Validates the user-typed name on a tag. Trims, collapses whitespace,
    /// caps length, rejects only-whitespace.
    public static func tagName(_ raw: String) -> Result<String, DomainError> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .failure(.validation(field: "tag", reason: "cannot be empty"))
        }
        guard trimmed.count <= 32 else {
            return .failure(.validation(field: "tag", reason: "must be 32 characters or fewer"))
        }
        let collapsed = trimmed.split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        return .success(collapsed)
    }

    /// Validates a free-form note. Allowed empty, capped at 10k.
    public static func note(_ raw: String) -> Result<String, DomainError> {
        guard raw.count <= 10_000 else {
            return .failure(.validation(field: "note", reason: "must be 10,000 characters or fewer"))
        }
        return .success(raw)
    }

    /// Returns the URL if it parses and uses an http(s) scheme. We do not
    /// hit the network here — that happens at unfurl time.
    public static func url(_ raw: String) -> Result<URL, DomainError> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            let url = URL(string: trimmed),
            let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https",
            url.host?.isEmpty == false
        else {
            return .failure(.validation(field: "url", reason: "must be a valid http(s) URL"))
        }
        return .success(url)
    }

    /// RFC 5322-lite. Good enough; the auth provider does the real check.
    public static func email(_ raw: String) -> Result<String, DomainError> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let pattern = #"^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$"#
        guard trimmed.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil else {
            return .failure(.validation(field: "email", reason: "doesn't look like an email"))
        }
        return .success(trimmed)
    }
}
