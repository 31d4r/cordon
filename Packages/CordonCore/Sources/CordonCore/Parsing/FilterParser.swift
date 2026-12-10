import Foundation

/// Parses Adblock Plus / EasyList and hosts-file syntax into ``FilterRule`` values.
///
/// Anything Safari can't express (scriptlets, `$redirect`, `$removeparam`, extended CSS,
/// HTML filters, regex rules) is counted as unsupported rather than approximated, so a
/// rule never blocks more than its author intended.
public struct FilterParser: Sendable {
    public enum LineResult: Hashable, Sendable {
        case rule(FilterRule)
        /// A `$badfilter` rule: removes an identical rule from the same list.
        case badfilter(NetworkRule)
        /// Comments, headers and blank lines.
        case ignored
        case unsupported
    }

    public init() {}

    public func parse(_ text: String) -> ParsedFilterList {
        var rules: [FilterRule] = []
        var badfilters: Set<NetworkRule> = []
        var unsupported = 0
        for line in text.split(whereSeparator: \.isNewline) {
            switch parseLine(line) {
            case .rule(let rule): rules.append(rule)
            case .badfilter(let rule): badfilters.insert(rule)
            case .ignored: break
            case .unsupported: unsupported += 1
            }
        }
        if !badfilters.isEmpty {
            rules.removeAll { rule in
                guard case .network(let network) = rule else { return false }
                return badfilters.contains(network)
            }
        }
        return ParsedFilterList(rules: rules, unsupportedCount: unsupported)
    }

    public func parseLine(_ rawLine: some StringProtocol) -> LineResult {
        let line = rawLine.trimmingCharacters(in: .whitespaces)
        guard !line.isEmpty else { return .ignored }
        if line.hasPrefix("!") || line.hasPrefix("[") { return .ignored }
        if let parts = Self.cosmeticParts(of: line) {
            return parseCosmetic(parts)
        }
        if line.hasPrefix("#") { return .ignored } // hosts-file comment
        switch Self.hostsEntry(line) {
        case .host(let host): return .rule(.network(NetworkRule(pattern: "||\(host)^")))
        case .ignored: return .ignored
        case .notHosts: break
        }
        if line.contains("$$") || line.contains("$@$") { return .unsupported } // HTML filtering
        return parseNetwork(line)
    }

    // MARK: - Cosmetic rules

    private enum CosmeticKind {
        case hide
        case exception
        case unsupported
    }

    private struct CosmeticParts {
        var domains: String
        var kind: CosmeticKind
        var body: String
    }

    /// Longest markers first so `#@#` isn't read as `#`.
    private static let cosmeticMarkers: [(String, CosmeticKind)] = [
        ("#@$?#", .unsupported), ("#$?#", .unsupported), ("#@?#", .unsupported),
        ("#@$#", .unsupported), ("#@%#", .unsupported), ("#?#", .unsupported),
        ("#$#", .unsupported), ("#%#", .unsupported), ("#@#", .exception), ("##", .hide),
    ]

    private static func cosmeticParts(of line: String) -> CosmeticParts? {
        var searchStart = line.startIndex
        while let hashIndex = line[searchStart...].firstIndex(of: "#") {
            let rest = line[hashIndex...]
            for (marker, kind) in cosmeticMarkers where rest.hasPrefix(marker) {
                let domains = String(line[..<hashIndex])
                guard looksLikeDomainList(domains) else { return nil }
                return CosmeticParts(domains: domains, kind: kind, body: String(rest.dropFirst(marker.count)))
            }
            searchStart = line.index(after: hashIndex)
        }
        return nil
    }

    private static func looksLikeDomainList(_ text: String) -> Bool {
        text.allSatisfy { $0.isLetter || $0.isNumber || ".-~,*_".contains($0) }
    }

    /// Procedural or style-changing selectors that Safari's `css-display-none` can't run.
    private static let extendedSelectorMarkers = [
        ":-abp-", ":has-text(", ":contains(", ":xpath(", ":upward(", ":matches-css", ":matches-path(",
        ":matches-attr(", ":matches-prop(", ":matches-media(", ":min-text-length(", ":watch-attr(",
        ":others(", ":remove(", ":remove-attr(", ":remove-class(", ":style(", ":if(", ":if-not(",
        ":nth-ancestor(", ":properties(", "[-ext-",
    ]

    private func parseCosmetic(_ parts: CosmeticParts) -> LineResult {
        let isException: Bool
        switch parts.kind {
        case .unsupported: return .unsupported
        case .hide: isException = false
        case .exception: isException = true
        }
        let selector = parts.body.trimmingCharacters(in: .whitespaces)
        guard !selector.isEmpty else { return .unsupported }
        // Hosts files use "####" banners; those aren't selectors.
        if parts.domains.isEmpty, selector.hasPrefix("#"),
           !(selector.dropFirst().first.map { $0.isLetter || $0 == "_" || $0 == "-" } ?? false) {
            return .ignored
        }
        if selector.hasPrefix("+js(") || selector.hasPrefix("^") { return .unsupported }
        guard selector.allSatisfy(\.isASCII), !selector.contains("{") else { return .unsupported }
        let lowered = selector.lowercased()
        if Self.extendedSelectorMarkers.contains(where: lowered.contains) { return .unsupported }
        guard let domains = Self.parseDomainList(parts.domains, separator: ",") else { return .unsupported }
        return .rule(.cosmetic(CosmeticRule(
            selector: selector,
            includedDomains: domains.included,
            excludedDomains: domains.excluded,
            isException: isException
        )))
    }

    /// Returns nil when any entry can't be used in Safari (wildcards, entities, non-ASCII),
    /// because silently dropping an entry could turn a site-specific rule into a global one.
    static func parseDomainList(_ text: String, separator: Character) -> (included: [String], excluded: [String])? {
        var included: [String] = []
        var excluded: [String] = []
        for rawEntry in text.split(separator: separator) {
            var entry = rawEntry.trimmingCharacters(in: .whitespaces).lowercased()
            guard !entry.isEmpty else { continue }
            let isNegated = entry.hasPrefix("~")
            if isNegated { entry.removeFirst() }
            if entry == "*", !isNegated { continue }
            guard DomainName.isValidRuleDomain(entry) else { return nil }
            if isNegated { excluded.append(entry) } else { included.append(entry) }
        }
        return (included, excluded)
    }

    // MARK: - Hosts files

    private enum HostsEntry {
        case host(String)
        case ignored
        case notHosts
    }

    private static let hostsAddresses: Set<String> = ["0.0.0.0", "127.0.0.1", "::", "::0", "::1", "0"]
    private static let hostsIgnoredNames: Set<String> = [
        "localhost", "localhost.localdomain", "local", "broadcasthost", "0.0.0.0",
        "ip6-localhost", "ip6-loopback", "ip6-localnet", "ip6-mcastprefix", "ip6-allnodes", "ip6-allrouters",
    ]

    private static func hostsEntry(_ line: String) -> HostsEntry {
        let content = line.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
        let fields = content.split(whereSeparator: { $0 == " " || $0 == "\t" })
        guard fields.count >= 2, hostsAddresses.contains(String(fields[0])) else { return .notHosts }
        let host = fields[1].lowercased()
        guard !hostsIgnoredNames.contains(host), host.contains("."), DomainName.isValidRuleDomain(host) else {
            return .ignored
        }
        return .host(host)
    }

    // MARK: - Network rules

    private func parseNetwork(_ line: String) -> LineResult {
        var body = Substring(line)
        let isException = body.hasPrefix("@@")
        if isException { body = body.dropFirst(2) }

        var optionsText: Substring?
        if let dollar = body.lastIndex(of: "$") {
            let candidate = body[body.index(after: dollar)...]
            if let first = candidate.first,
               first.isLetter || first == "~" || candidate.hasPrefix("1p") || candidate.hasPrefix("3p") {
                optionsText = candidate
                body = body[..<dollar]
            }
        }

        let pattern = String(body)
        if pattern.count > 1, pattern.hasPrefix("/"), pattern.hasSuffix("/") { return .unsupported } // regex
        guard pattern.allSatisfy({ $0.isASCII && !$0.isWhitespace }) else { return .unsupported }

        var rule = NetworkRule(pattern: pattern, isException: isException)
        var isBadfilter = false
        if let optionsText {
            guard Self.apply(options: optionsText, to: &rule, isBadfilter: &isBadfilter) else { return .unsupported }
        }

        let matchesEverything = pattern.allSatisfy { "*|^".contains($0) }
        if matchesEverything, rule.includedDomains.isEmpty, rule.resourceTypes.isEmpty,
           rule.party == nil, !rule.isDocumentWide {
            return .unsupported
        }
        return isBadfilter ? .badfilter(rule) : .rule(.network(rule))
    }

    /// Applies `$`-options. Returns false when any option has no Safari equivalent.
    private static func apply(options: Substring, to rule: inout NetworkRule, isBadfilter: inout Bool) -> Bool {
        var types: Set<ResourceType> = []
        var negatedTypes: Set<ResourceType> = []
        var hasUnmappableType = false

        for rawOption in options.split(separator: ",") {
            var name = rawOption.trimmingCharacters(in: .whitespaces)
            var value: String?
            if let equals = name.firstIndex(of: "=") {
                value = String(name[name.index(after: equals)...])
                name = String(name[..<equals])
            }
            name = name.lowercased()
            let isNegated = name.hasPrefix("~")
            if isNegated { name.removeFirst() }

            switch name {
            case "third-party", "3p":
                rule.party = isNegated ? .firstParty : .thirdParty
            case "first-party", "1p":
                rule.party = isNegated ? .thirdParty : .firstParty
            case "match-case":
                rule.isCaseSensitive = !isNegated
            case "important", "all":
                break
            case "badfilter":
                isBadfilter = true
            case "domain", "from":
                guard let value, let domains = parseDomainList(value, separator: "|") else { return false }
                rule.includedDomains = domains.included
                rule.excludedDomains = domains.excluded
            case "document", "doc":
                if rule.isException {
                    rule.isDocumentWide = true
                } else if !isNegated {
                    types.insert(.document)
                }
            case "popup":
                if !isNegated { types.insert(.popup) }
            case "object", "object-subrequest", "webrtc":
                if !isNegated { hasUnmappableType = true }
            default:
                guard let type = ResourceType(filterOption: name) else { return false }
                if isNegated { negatedTypes.insert(type) } else { types.insert(type) }
            }
        }

        if types.isEmpty, !negatedTypes.isEmpty {
            types = ResourceType.negationBase.subtracting(negatedTypes)
            if types.isEmpty { return false }
        }
        if types.isEmpty, hasUnmappableType { return false }
        rule.resourceTypes = types
        return true
    }
}
