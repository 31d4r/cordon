import Foundation

/// One Safari content blocker extension. Each bucket is compiled into its own rule list,
/// so every bucket gets Safari's full per-extension rule budget.
public enum BlockerBucket: String, Codable, CaseIterable, Sendable, Identifiable {
    case ads
    case privacy
    case annoyances
    case security
    /// Regional lists plus the user's own rules.
    case custom

    public var id: String { rawValue }

    /// Suffix appended to the app bundle identifier to form the extension bundle identifier.
    /// Must match `PRODUCT_BUNDLE_IDENTIFIER` of the matching extension target.
    public var extensionSuffix: String {
        switch self {
        case .ads: "ContentBlocker.Ads"
        case .privacy: "ContentBlocker.Privacy"
        case .annoyances: "ContentBlocker.Annoyances"
        case .security: "ContentBlocker.Security"
        case .custom: "ContentBlocker.Custom"
        }
    }

    public func extensionIdentifier(appBundleIdentifier: String) -> String {
        "\(appBundleIdentifier).\(extensionSuffix)"
    }

    /// File name of the compiled Safari rule list inside the blockers directory.
    public var fileName: String { "\(rawValue).json" }
}
