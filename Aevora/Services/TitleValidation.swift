import Foundation

/// Shared UTF-8 byte and normalization rules for user-authored titles and names.
/// Reading legacy records remains non-destructive so existing data stay readable and editable.
nonisolated enum TitleValidation {
    static let maxUTF8Bytes = 32_768
    static let maxProfileCharacters = 60

    enum Issue: Error, Equatable, LocalizedError, Sendable {
        case empty
        case tooLongUTF8(actualBytes: Int, maxBytes: Int)
        case tooLongCharacters(actualCharacters: Int, maxCharacters: Int)

        var errorDescription: String? {
            switch self {
            case .empty:
                String(localized: "Le titre ne peut pas être vide.")
            case .tooLongUTF8(let actualBytes, let maxBytes):
                String(localized: "Ce texte est trop long (\(actualBytes) octets UTF-8 sur \(maxBytes) maximum).")
            case .tooLongCharacters(let actualCharacters, let maxCharacters):
                String(localized: "Ce nom est trop long (\(actualCharacters) caractères sur \(maxCharacters) maximum).")
            }
        }
    }

    static func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func utf8ByteCount(_ value: String) -> Int {
        normalize(value).utf8.count
    }

    static func validateRequired(
        _ value: String,
        maxBytes: Int = maxUTF8Bytes
    ) -> Result<String, Issue> {
        let normalized = normalize(value)
        guard !normalized.isEmpty else {
            return .failure(.empty)
        }
        let byteCount = normalized.utf8.count
        guard byteCount <= maxBytes else {
            return .failure(.tooLongUTF8(actualBytes: byteCount, maxBytes: maxBytes))
        }
        return .success(normalized)
    }

    static func validateOptional(
        _ value: String,
        maxBytes: Int = maxUTF8Bytes
    ) -> Result<String?, Issue> {
        let normalized = normalize(value)
        guard !normalized.isEmpty else {
            return .success(nil)
        }
        let byteCount = normalized.utf8.count
        guard byteCount <= maxBytes else {
            return .failure(.tooLongUTF8(actualBytes: byteCount, maxBytes: maxBytes))
        }
        return .success(normalized)
    }

    static func validateProfileName(
        _ value: String,
        maxCharacters: Int = maxProfileCharacters,
        maxBytes: Int = maxUTF8Bytes
    ) -> Result<String, Issue> {
        let normalized = normalize(value)
        guard !normalized.isEmpty else {
            return .failure(.empty)
        }
        if normalized.count > maxCharacters {
            return .failure(.tooLongCharacters(actualCharacters: normalized.count, maxCharacters: maxCharacters))
        }
        let byteCount = normalized.utf8.count
        if byteCount > maxBytes {
            return .failure(.tooLongUTF8(actualBytes: byteCount, maxBytes: maxBytes))
        }
        return .success(normalized)
    }

    static func isValidArchiveRequired(_ value: String, maxBytes: Int = maxUTF8Bytes) -> Bool {
        !normalize(value).isEmpty && value.utf8.count <= maxBytes
    }

    static func isValidArchiveOptional(_ value: String, maxBytes: Int = maxUTF8Bytes) -> Bool {
        value.utf8.count <= maxBytes
    }
}
