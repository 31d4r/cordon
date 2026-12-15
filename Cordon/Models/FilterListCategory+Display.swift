import CordonCore
import Foundation

extension FilterListCategory {
    var title: LocalizedStringResource {
        switch self {
        case .ads: "Ads"
        case .privacy: "Privacy"
        case .annoyances: "Annoyances"
        case .security: "Security"
        case .regional: "Regional"
        }
    }
}
