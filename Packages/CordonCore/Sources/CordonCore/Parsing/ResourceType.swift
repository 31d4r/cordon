import Foundation

/// Safari content blocker resource types that Adblock Plus options map onto.
/// Raw values are the exact strings Safari expects in `resource-type`.
public enum ResourceType: String, Codable, Hashable, Sendable, CaseIterable, Comparable {
    case document
    case childDocument = "child-document"
    case image
    case styleSheet = "style-sheet"
    case script
    case font
    case media
    case popup
    case ping
    case fetch
    case websocket
    case other

    /// What `~script` style negations are taken relative to. Matches Adblock Plus, where a
    /// negated type never includes the page itself or popups.
    public static let negationBase: Set<ResourceType> = [
        .childDocument, .image, .styleSheet, .script, .font, .media, .ping, .fetch, .websocket, .other,
    ]

    /// Maps an Adblock Plus or uBlock Origin type option. Returns nil for options that
    /// aren't resource types.
    public init?(filterOption: String) {
        switch filterOption {
        case "script": self = .script
        case "image": self = .image
        case "stylesheet", "css": self = .styleSheet
        case "font": self = .font
        case "media": self = .media
        case "xmlhttprequest", "xhr": self = .fetch
        case "websocket": self = .websocket
        case "ping", "beacon": self = .ping
        case "subdocument", "frame": self = .childDocument
        case "other": self = .other
        default: return nil
        }
    }

    public static func < (lhs: ResourceType, rhs: ResourceType) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
