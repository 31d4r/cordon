import Foundation

/// One rule in Safari's content blocker JSON format.
/// See Apple's "Creating a content blocker" for the field reference.
public struct ContentBlockerRule: Codable, Hashable, Sendable {
    public struct Trigger: Codable, Hashable, Sendable {
        public var urlFilter: String
        public var isCaseSensitive: Bool?
        public var ifDomain: [String]?
        public var unlessDomain: [String]?
        public var resourceType: [String]?
        public var loadType: [String]?

        public init(
            urlFilter: String,
            isCaseSensitive: Bool? = nil,
            ifDomain: [String]? = nil,
            unlessDomain: [String]? = nil,
            resourceType: [String]? = nil,
            loadType: [String]? = nil
        ) {
            self.urlFilter = urlFilter
            self.isCaseSensitive = isCaseSensitive
            self.ifDomain = ifDomain
            self.unlessDomain = unlessDomain
            self.resourceType = resourceType
            self.loadType = loadType
        }

        enum CodingKeys: String, CodingKey {
            case urlFilter = "url-filter"
            case isCaseSensitive = "url-filter-is-case-sensitive"
            case ifDomain = "if-domain"
            case unlessDomain = "unless-domain"
            case resourceType = "resource-type"
            case loadType = "load-type"
        }
    }

    public enum ActionType: String, Codable, Hashable, Sendable {
        case block
        case blockCookies = "block-cookies"
        case cssDisplayNone = "css-display-none"
        case ignorePreviousRules = "ignore-previous-rules"
        case makeHTTPS = "make-https"
    }

    public struct Action: Codable, Hashable, Sendable {
        public var type: ActionType
        public var selector: String?

        public init(type: ActionType, selector: String? = nil) {
            self.type = type
            self.selector = selector
        }
    }

    public var trigger: Trigger
    public var action: Action

    public init(trigger: Trigger, action: Action) {
        self.trigger = trigger
        self.action = action
    }

    /// A rule that never matches. Safari refuses an empty rule array, so an empty or
    /// paused blocker serves this single rule instead.
    public static let placeholder = ContentBlockerRule(
        trigger: Trigger(urlFilter: "^cordon-placeholder-never-matches:"),
        action: Action(type: .block)
    )

    /// Domains in Safari's subdomain-matching form ("*example.com").
    static func domainList(_ domains: [String]) -> [String]? {
        domains.isEmpty ? nil : domains.map { "*\($0)" }
    }
}
