import Foundation

/// How filter lists are grouped in the UI. Each category feeds exactly one ``BlockerBucket``.
public enum FilterListCategory: String, Codable, CaseIterable, Sendable, Identifiable {
    case ads
    case privacy
    case annoyances
    case security
    case regional

    public var id: String { rawValue }

    public var bucket: BlockerBucket {
        switch self {
        case .ads: .ads
        case .privacy: .privacy
        case .annoyances: .annoyances
        case .security: .security
        case .regional: .custom
        }
    }
}
