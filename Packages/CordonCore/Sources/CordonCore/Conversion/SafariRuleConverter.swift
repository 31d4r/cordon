import Foundation

/// Converts parsed network rules into Safari content blocker rules.
public struct SafariRuleConverter: Sendable {
    /// Matches any scheme and any number of subdomains before the domain of a `||` rule.
    static let domainAnchor = #"^[a-z][a-z0-9.+-]*://([a-z0-9_-]+\.)*"#
    /// Adblock Plus `^`: a separator character. Safari has no "or end of URL", but Safari
    /// URLs always have a path, so `||example.com^` still matches the bare domain.
    static let separatorClass = "[/:?=&]"
    /// Very long patterns slow Safari's compiler and are almost always junk.
    static let maximumURLFilterLength = 2_048

    public init() {}

    /// Returns nil when the rule can't be expressed in Safari's format.
    public func convert(_ rule: NetworkRule) -> ContentBlockerRule? {
        if rule.isDocumentWide {
            return documentWideException(for: rule)
        }
        guard let urlFilter = Self.urlFilter(for: rule.pattern) else { return nil }
        var trigger = ContentBlockerRule.Trigger(urlFilter: urlFilter)
        if rule.isCaseSensitive {
            trigger.isCaseSensitive = true
        }
        // Safari can't combine if-domain and unless-domain. Positive domains matter
        // most; ignoring the exclusions only means a few extra pages are covered.
        if !rule.includedDomains.isEmpty {
            trigger.ifDomain = ContentBlockerRule.domainList(rule.includedDomains)
        } else if !rule.excludedDomains.isEmpty {
            trigger.unlessDomain = ContentBlockerRule.domainList(rule.excludedDomains)
        }
        if !rule.resourceTypes.isEmpty {
            trigger.resourceType = rule.resourceTypes.sorted().map(\.rawValue)
        }
        switch rule.party {
        case .firstParty: trigger.loadType = ["first-party"]
        case .thirdParty: trigger.loadType = ["third-party"]
        case nil: break
        }
        let action = ContentBlockerRule.Action(type: rule.isException ? .ignorePreviousRules : .block)
        return ContentBlockerRule(trigger: trigger, action: action)
    }

    /// `@@||example.com^$document` becomes "ignore every earlier rule on example.com".
    private func documentWideException(for rule: NetworkRule) -> ContentBlockerRule? {
        guard rule.isException, rule.includedDomains.isEmpty, rule.pattern.hasPrefix("||") else { return nil }
        var domain = Substring(rule.pattern.dropFirst(2))
        while let last = domain.last, "^|/".contains(last) {
            domain = domain.dropLast()
        }
        let host = domain.lowercased()
        guard DomainName.isValidRuleDomain(host) else { return nil }
        return ContentBlockerRule(
            trigger: .init(urlFilter: ".*", ifDomain: ["*\(host)"]),
            action: .init(type: .ignorePreviousRules)
        )
    }

    /// Translates an Adblock Plus pattern into Safari's regular expression subset.
    static func urlFilter(for pattern: String) -> String? {
        guard pattern.allSatisfy(\.isASCII) else { return nil }
        var characters = Substring(pattern)
        var prefix = ""
        if characters.hasPrefix("||") {
            prefix = domainAnchor
            characters = characters.dropFirst(2)
        } else if characters.hasPrefix("|") {
            prefix = "^"
            characters = characters.dropFirst()
        }
        var hasEndAnchor = false
        if characters.hasSuffix("|") {
            hasEndAnchor = true
            characters = characters.dropLast()
        }

        var body = ""
        for character in characters {
            switch character {
            case "*": body += ".*"
            case "^": body += separatorClass
            case ".", "+", "?", "(", ")", "[", "]", "{", "}", "\\", "$", "|":
                body += "\\\(character)"
            default: body.append(character)
            }
        }
        if prefix.isEmpty {
            while body.hasPrefix(".*") { body.removeFirst(2) }
        }
        if !hasEndAnchor {
            while body.hasSuffix(".*") { body.removeLast(2) }
        }

        var result = prefix + body + (hasEndAnchor ? "$" : "")
        if result.isEmpty || result == "^" || result == "$" {
            result = ".*"
        }
        guard result.utf8.count <= maximumURLFilterLength else { return nil }
        return result
    }
}
