import Foundation

/// A parsed filter rule, independent of Safari's JSON format.
public enum FilterRule: Hashable, Sendable {
    case network(NetworkRule)
    case cosmetic(CosmeticRule)

    public var isException: Bool {
        switch self {
        case .network(let rule): rule.isException
        case .cosmetic(let rule): rule.isException
        }
    }
}

/// A URL blocking rule such as `||ads.example.com^$third-party` or an `@@` exception.
public struct NetworkRule: Hashable, Sendable {
    public enum Party: String, Hashable, Sendable {
        case firstParty
        case thirdParty
    }

    /// The Adblock Plus pattern without the `@@` prefix and without options.
    public var pattern: String
    public var isException: Bool
    /// Empty means every resource type.
    public var resourceTypes: Set<ResourceType>
    public var party: Party?
    public var includedDomains: [String]
    public var excludedDomains: [String]
    public var isCaseSensitive: Bool
    /// `@@||example.com^$document`: turns off every rule on pages of that site.
    public var isDocumentWide: Bool

    public init(
        pattern: String,
        isException: Bool = false,
        resourceTypes: Set<ResourceType> = [],
        party: Party? = nil,
        includedDomains: [String] = [],
        excludedDomains: [String] = [],
        isCaseSensitive: Bool = false,
        isDocumentWide: Bool = false
    ) {
        self.pattern = pattern
        self.isException = isException
        self.resourceTypes = resourceTypes
        self.party = party
        self.includedDomains = includedDomains
        self.excludedDomains = excludedDomains
        self.isCaseSensitive = isCaseSensitive
        self.isDocumentWide = isDocumentWide
    }
}

/// An element hiding rule such as `example.com##.banner` or a `#@#` exception.
public struct CosmeticRule: Hashable, Sendable {
    public var selector: String
    public var includedDomains: [String]
    public var excludedDomains: [String]
    public var isException: Bool

    public init(
        selector: String,
        includedDomains: [String] = [],
        excludedDomains: [String] = [],
        isException: Bool = false
    ) {
        self.selector = selector
        self.includedDomains = includedDomains
        self.excludedDomains = excludedDomains
        self.isException = isException
    }
}

/// The result of parsing one filter list.
public struct ParsedFilterList: Hashable, Sendable {
    public var rules: [FilterRule]
    /// Lines that are valid in some blocker but can't be expressed in Safari's format,
    /// such as scriptlets, `$redirect` or extended CSS.
    public var unsupportedCount: Int

    public init(rules: [FilterRule] = [], unsupportedCount: Int = 0) {
        self.rules = rules
        self.unsupportedCount = unsupportedCount
    }
}
