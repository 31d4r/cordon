import Foundation

/// Turns element hiding rules into `css-display-none` rules.
///
/// Selectors that share the same domain conditions are joined into one rule, which keeps
/// generic hiding from eating the rule budget. Exceptions (`#@#`) are resolved here because
/// Safari's `ignore-previous-rules` can't target a single selector.
struct CosmeticRuleGrouper {
    /// Keeps each joined selector list small enough that one bad selector hides little.
    static let selectorsPerRule = 250

    struct Output {
        var specific: [ContentBlockerRule] = []
        var generic: [ContentBlockerRule] = []
    }

    static func group(_ rules: [CosmeticRule]) -> Output {
        var genericExceptions: Set<String> = []
        var domainExceptions: [String: Set<String>] = [:]
        for rule in rules where rule.isException {
            if rule.includedDomains.isEmpty {
                genericExceptions.insert(rule.selector)
            } else {
                domainExceptions[rule.selector, default: []].formUnion(rule.includedDomains)
            }
        }

        var generic = SelectorGroups()
        var specific = SelectorGroups()
        for rule in rules where !rule.isException {
            let exceptions = domainExceptions[rule.selector] ?? []
            if rule.includedDomains.isEmpty {
                guard !genericExceptions.contains(rule.selector) else { continue }
                let unless = Set(rule.excludedDomains).union(exceptions).sorted()
                generic.add(rule.selector, key: unless)
            } else {
                let domains = Set(rule.includedDomains).subtracting(exceptions)
                guard !domains.isEmpty else { continue }
                specific.add(rule.selector, key: domains.sorted())
            }
        }

        var output = Output()
        output.specific = specific.rules { domains in
            ContentBlockerRule.Trigger(urlFilter: ".*", ifDomain: ContentBlockerRule.domainList(domains))
        }
        output.generic = generic.rules { unless in
            ContentBlockerRule.Trigger(urlFilter: ".*", unlessDomain: ContentBlockerRule.domainList(unless))
        }
        return output
    }
}

/// Selectors grouped by a domain key, in first-seen order so output is deterministic.
private struct SelectorGroups {
    private var keys: [[String]] = []
    private var selectors: [[String]: [String]] = [:]
    private var seen: [[String]: Set<String>] = [:]

    mutating func add(_ selector: String, key: [String]) {
        if selectors[key] == nil {
            keys.append(key)
            selectors[key] = []
        }
        guard seen[key, default: []].insert(selector).inserted else { return }
        selectors[key, default: []].append(selector)
    }

    func rules(trigger: ([String]) -> ContentBlockerRule.Trigger) -> [ContentBlockerRule] {
        var result: [ContentBlockerRule] = []
        for key in keys {
            let all = selectors[key] ?? []
            var start = 0
            while start < all.count {
                let end = min(start + CosmeticRuleGrouper.selectorsPerRule, all.count)
                let selector = all[start..<end].joined(separator: ", ")
                result.append(ContentBlockerRule(
                    trigger: trigger(key),
                    action: .init(type: .cssDisplayNone, selector: selector)
                ))
                start = end
            }
        }
        return result
    }
}
