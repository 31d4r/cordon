import CordonCore
import Foundation

extension BlockerBucket {
    /// Matches the extension display name the user sees in Safari's settings.
    var title: LocalizedStringResource {
        switch self {
        case .ads: "Cordon Ads"
        case .privacy: "Cordon Privacy"
        case .annoyances: "Cordon Annoyances"
        case .security: "Cordon Security"
        case .custom: "Cordon Custom"
        }
    }

    var systemImage: String {
        switch self {
        case .ads: "rectangle.badge.xmark"
        case .privacy: "eye.slash"
        case .annoyances: "bell.slash"
        case .security: "exclamationmark.shield"
        case .custom: "slider.horizontal.3"
        }
    }
}
