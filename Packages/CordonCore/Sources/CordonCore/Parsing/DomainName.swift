import Foundation

/// Validation and normalization for domain names used in rules and the allowlist.
public enum DomainName {
    /// Turns what a user typed ("https://www.Example.com/page") into a bare domain
    /// ("example.com"). Returns nil for input that isn't a plain ASCII domain.
    public static func normalized(_ input: String) -> String? {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let schemeRange = text.range(of: "://") {
            text = String(text[schemeRange.upperBound...])
        }
        if let end = text.firstIndex(where: { "/?#".contains($0) }) {
            text = String(text[..<end])
        }
        if let at = text.lastIndex(of: "@") {
            text = String(text[text.index(after: at)...])
        }
        if let colon = text.firstIndex(of: ":") {
            text = String(text[..<colon])
        }
        while text.hasSuffix(".") {
            text.removeLast()
        }
        for prefix in ["*.", "www."] where text.hasPrefix(prefix) {
            text.removeFirst(prefix.count)
        }
        guard text.contains("."), isValidRuleDomain(text) else { return nil }
        return text
    }

    /// True for a lowercase ASCII host name, as Safari requires in `if-domain`.
    /// Wildcards and entity domains ("example.*") are rejected.
    public static func isValidRuleDomain(_ domain: String) -> Bool {
        guard !domain.isEmpty, domain.utf8.count <= 253 else { return false }
        let labels = domain.split(separator: ".", omittingEmptySubsequences: false)
        return labels.allSatisfy { label in
            guard !label.isEmpty, label.utf8.count <= 63 else { return false }
            guard label.first != "-", label.last != "-" else { return false }
            return label.utf8.allSatisfy { byte in
                (byte >= 0x61 && byte <= 0x7A) // a-z
                    || (byte >= 0x30 && byte <= 0x39) // 0-9
                    || byte == 0x2D // -
                    || byte == 0x5F // _
            }
        }
    }
}
