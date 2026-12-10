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

    var summary: LocalizedStringResource {
        switch self {
        case .ads: "Blocks ads and ad servers."
        case .privacy: "Blocks trackers and analytics that follow you across websites."
        case .annoyances: "Hides cookie banners, social widgets and pop-ups. Can break some websites."
        case .security: "Blocks known malware and phishing websites."
        case .regional: "Extra ad blocking for websites in a specific language. Turn on the ones you read."
        }
    }
}
