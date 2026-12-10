import Foundation

/// Raw text of one downloaded filter list.
public struct FilterListSource: Sendable {
    public let list: FilterList
    public let text: String

    public init(list: FilterList, text: String) {
        self.list = list
        self.text = text
    }
}

/// What ended up in one Safari blocker.
public struct BucketReport: Codable, Hashable, Sendable {
    public var ruleCount: Int
    /// Rules left out because the bucket hit the rule limit.
    public var droppedCount: Int
    /// Lines Safari can't express (scriptlets, `$redirect`, extended CSS and so on).
    public var unsupportedCount: Int
    /// Rules that were identical to an earlier rule after conversion.
    public var duplicateCount: Int
    public var listIDs: [String]

    public init(ruleCount: Int = 0, droppedCount: Int = 0, unsupportedCount: Int = 0, duplicateCount: Int = 0, listIDs: [String] = []) {
        self.ruleCount = ruleCount
        self.droppedCount = droppedCount
        self.unsupportedCount = unsupportedCount
        self.duplicateCount = duplicateCount
        self.listIDs = listIDs
    }
}

/// How the user's own rules were understood.
public struct CustomRulesReport: Codable, Hashable, Sendable {
    public var acceptedCount: Int
    public var unsupportedCount: Int

    public init(acceptedCount: Int = 0, unsupportedCount: Int = 0) {
        self.acceptedCount = acceptedCount
        self.unsupportedCount = unsupportedCount
    }
}

public struct CompiledBlockers: Sendable {
    /// Every bucket is present; a bucket with nothing to block has an empty array.
    public var rules: [BlockerBucket: [ContentBlockerRule]]
    public var reports: [BlockerBucket: BucketReport]
    public var customRules: CustomRulesReport
}

/// Builds the Safari rule list for every ``BlockerBucket``.
///
/// Order inside a bucket: blocking rules, then element hiding, then exceptions, then the
/// allowlist. Safari's `ignore-previous-rules` only cancels rules above it, so exceptions
/// and the allowlist must come last. User exceptions and the allowlist go into every
/// bucket, because each Safari blocker is evaluated on its own.
public struct BlockerCompiler: Sendable {
    /// Safari's documented maximum per content blocker extension.
    public static let safariRuleLimit = 150_000
    /// Default budget, with headroom below Safari's limit.
    public static let defaultRuleLimit = 149_000
    /// Allowlisted domains per `ignore-previous-rules` rule.
    static let allowlistDomainsPerRule = 250

    public let ruleLimit: Int

    public init(ruleLimit: Int = BlockerCompiler.defaultRuleLimit) {
        precondition(ruleLimit > 0 && ruleLimit < BlockerCompiler.safariRuleLimit)
        self.ruleLimit = ruleLimit
    }

    /// - Parameters:
    ///   - sources: Enabled lists in priority order. Earlier lists win when a bucket is full.
    ///   - customRules: The user's rules, one per line, in Adblock Plus syntax.
    ///   - allowlist: Normalized domains where nothing is blocked.
    public func compile(sources: [FilterListSource], customRules: String, allowlist: [String]) -> CompiledBlockers {
        let parser = FilterParser()
        var inputs: [BlockerBucket: BucketInput] = [:]
        for source in sources {
            let bucket = source.list.category.bucket
            inputs[bucket, default: BucketInput()].add(parser.parse(source.text), listID: source.list.id)
        }

        let user = parser.parse(customRules)
        var userBlocks = BucketInput()
        var userExceptions = BucketInput()
        for rule in user.rules {
            if rule.isException {
                userExceptions.add(rule)
            } else {
                userBlocks.add(rule)
            }
        }
        userBlocks.unsupportedCount = user.unsupportedCount
        // The user's own blocking rules go first so they survive the limit.
        var custom = userBlocks
        custom.merge(inputs[.custom] ?? BucketInput())
        inputs[.custom] = custom

        let allowlistRules = Self.allowlistRules(for: allowlist)
        var rules: [BlockerBucket: [ContentBlockerRule]] = [:]
        var reports: [BlockerBucket: BucketReport] = [:]
        for bucket in BlockerBucket.allCases {
            var input = inputs[bucket] ?? BucketInput()
            input.merge(userExceptions)
            let built = build(input, allowlistRules: allowlistRules)
            rules[bucket] = built.rules
            reports[bucket] = built.report
        }
        return CompiledBlockers(
            rules: rules,
            reports: reports,
            customRules: CustomRulesReport(acceptedCount: user.rules.count, unsupportedCount: user.unsupportedCount)
        )
    }

    private func build(_ input: BucketInput, allowlistRules: [ContentBlockerRule]) -> (rules: [ContentBlockerRule], report: BucketReport) {
        let converter = SafariRuleConverter()
        var report = BucketReport(unsupportedCount: input.unsupportedCount, listIDs: input.listIDs)
        var seen: Set<ContentBlockerRule> = []

        func unique(_ candidates: [ContentBlockerRule]) -> [ContentBlockerRule] {
            var result: [ContentBlockerRule] = []
            result.reserveCapacity(candidates.count)
            for rule in candidates {
                if seen.insert(rule).inserted {
                    result.append(rule)
                } else {
                    report.duplicateCount += 1
                }
            }
            return result
        }

        func converted(_ networkRules: [NetworkRule]) -> [ContentBlockerRule] {
            var result: [ContentBlockerRule] = []
            result.reserveCapacity(networkRules.count)
            for rule in networkRules {
                if let safariRule = converter.convert(rule) {
                    result.append(safariRule)
                } else {
                    report.unsupportedCount += 1
                }
            }
            return result
        }

        let blocks = unique(converted(input.networkBlocks))
        let cosmetic = CosmeticRuleGrouper.group(input.cosmeticRules)
        let specificCSS = unique(cosmetic.specific)
        let genericCSS = unique(cosmetic.generic)
        var exceptions = unique(converted(input.networkExceptions))

        // Exceptions and the allowlist are never dropped for blocking rules; dropping them
        // would make Cordon block more than the lists intend.
        let reserved = allowlistRules.count
        if exceptions.count + reserved > ruleLimit {
            let keep = max(0, ruleLimit - reserved)
            report.droppedCount += exceptions.count - keep
            exceptions = Array(exceptions.prefix(keep))
        }
        var budget = ruleLimit - reserved - exceptions.count

        func take(_ candidates: [ContentBlockerRule]) -> ArraySlice<ContentBlockerRule> {
            let kept = candidates.prefix(max(0, budget))
            budget -= kept.count
            report.droppedCount += candidates.count - kept.count
            return kept
        }

        // Priority when full: network blocking, then site-specific hiding, then generic hiding.
        let keptBlocks = take(blocks)
        let keptSpecific = take(specificCSS)
        let keptGeneric = take(genericCSS)

        var output: [ContentBlockerRule] = []
        output.reserveCapacity(ruleLimit - budget)
        output += keptBlocks
        output += keptGeneric
        output += keptSpecific
        output += exceptions
        output += allowlistRules.prefix(ruleLimit)
        report.ruleCount = output.count
        return (output, report)
    }

    static func allowlistRules(for domains: [String]) -> [ContentBlockerRule] {
        var unique: [String] = []
        var seen: Set<String> = []
        for domain in domains where DomainName.isValidRuleDomain(domain) && seen.insert(domain).inserted {
            unique.append(domain)
        }
        var rules: [ContentBlockerRule] = []
        var start = 0
        while start < unique.count {
            let end = min(start + allowlistDomainsPerRule, unique.count)
            rules.append(ContentBlockerRule(
                trigger: .init(urlFilter: ".*", ifDomain: ContentBlockerRule.domainList(Array(unique[start..<end]))),
                action: .init(type: .ignorePreviousRules)
            ))
            start = end
        }
        return rules
    }
}

/// Parsed rules collected for one bucket before conversion.
private struct BucketInput {
    var networkBlocks: [NetworkRule] = []
    var networkExceptions: [NetworkRule] = []
    var cosmeticRules: [CosmeticRule] = []
    var unsupportedCount = 0
    var listIDs: [String] = []

    mutating func add(_ parsed: ParsedFilterList, listID: String) {
        listIDs.append(listID)
        unsupportedCount += parsed.unsupportedCount
        for rule in parsed.rules {
            add(rule)
        }
    }

    mutating func add(_ rule: FilterRule) {
        switch rule {
        case .network(let network):
            if network.isException {
                networkExceptions.append(network)
            } else {
                networkBlocks.append(network)
            }
        case .cosmetic(let cosmetic):
            cosmeticRules.append(cosmetic)
        }
    }

    mutating func merge(_ other: BucketInput) {
        networkBlocks += other.networkBlocks
        networkExceptions += other.networkExceptions
        cosmeticRules += other.cosmeticRules
        unsupportedCount += other.unsupportedCount
        listIDs += other.listIDs
    }
}
