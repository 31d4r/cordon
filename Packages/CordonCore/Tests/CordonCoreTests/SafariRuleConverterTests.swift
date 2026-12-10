import Foundation
import Testing
@testable import CordonCore

@Suite("Safari rule converter")
struct SafariRuleConverterTests {
    let converter = SafariRuleConverter()
    let parser = FilterParser()

    private func convert(_ line: String) throws -> ContentBlockerRule {
        guard case .rule(.network(let rule)) = parser.parseLine(line) else {
            Issue.record("Not a network rule: \(line)")
            throw CancellationError()
        }
        return try #require(converter.convert(rule))
    }

    @Test func domainAnchorPattern() throws {
        let rule = try convert("||ads.example.com^")
        #expect(rule.trigger.urlFilter == #"^[a-z][a-z0-9.+-]*://([a-z0-9_-]+\.)*ads\.example\.com[/:?=&]"#)
        #expect(rule.action.type == .block)
        #expect(rule.trigger.resourceType == nil)
    }

    @Test("Pattern translation", arguments: [
        ("/banner/*/ad.", #"/banner/.*/ad\."#),
        ("|https://ads.", #"^https://ads\."#),
        ("swf|", #"swf$"#),
        ("*ad_*.js", #"ad_.*\.js"#),
        ("a+b?(c)", #"a\+b\?\(c\)"#),
    ])
    func patternTranslation(_ pattern: String, _ expected: String) {
        #expect(SafariRuleConverter.urlFilter(for: pattern) == expected)
    }

    @Test func optionsBecomeTriggerFields() throws {
        let rule = try convert("||tracker.net^$third-party,script,image,domain=news.com|blog.com")
        #expect(rule.trigger.loadType == ["third-party"])
        #expect(rule.trigger.resourceType == ["image", "script"])
        #expect(rule.trigger.ifDomain == ["*news.com", "*blog.com"])
        #expect(rule.trigger.unlessDomain == nil)
    }

    @Test func excludedDomainsBecomeUnlessDomain() throws {
        let rule = try convert("/ads.js$domain=~example.com")
        #expect(rule.trigger.unlessDomain == ["*example.com"])
        #expect(rule.trigger.ifDomain == nil)
    }

    @Test func exceptionBecomesIgnorePreviousRules() throws {
        let rule = try convert("@@||cdn.example.com/player.js$script")
        #expect(rule.action.type == .ignorePreviousRules)
        #expect(rule.trigger.resourceType == ["script"])
    }

    @Test func documentExceptionCoversWholeSite() throws {
        let rule = try convert("@@||bank.example^$document")
        #expect(rule.trigger.urlFilter == ".*")
        #expect(rule.trigger.ifDomain == ["*bank.example"])
        #expect(rule.action.type == .ignorePreviousRules)
    }

    @Test func caseSensitiveFlag() throws {
        #expect(try convert("/AdBanner/ad$match-case").trigger.isCaseSensitive == true)
        #expect(try convert("/adbanner/ad").trigger.isCaseSensitive == nil)
    }

    @Test func encodesSafariKeys() throws {
        let rule = try convert("||tracker.net^$third-party,domain=news.com")
        let data = try JSONEncoder.cordon.encode(rule)
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains(#""url-filter":"#))
        #expect(json.contains(#""load-type":["third-party"]"#))
        #expect(json.contains(#""if-domain":["*news.com"]"#))
        #expect(!json.contains("unless-domain"))
        #expect(!json.contains("selector"))
    }

    @Test func groupsElementHidingBySameDomains() {
        let output = CosmeticRuleGrouper.group([
            CosmeticRule(selector: ".a"),
            CosmeticRule(selector: ".b"),
            CosmeticRule(selector: ".c", includedDomains: ["news.com"]),
            CosmeticRule(selector: ".d", includedDomains: ["news.com"]),
        ])
        #expect(output.generic.count == 1)
        #expect(output.generic.first?.action == .init(type: .cssDisplayNone, selector: ".a, .b"))
        #expect(output.specific.count == 1)
        #expect(output.specific.first?.trigger.ifDomain == ["*news.com"])
        #expect(output.specific.first?.action.selector == ".c, .d")
    }

    @Test func elementHidingExceptions() {
        let output = CosmeticRuleGrouper.group([
            CosmeticRule(selector: ".ad"),
            CosmeticRule(selector: ".banner"),
            CosmeticRule(selector: ".banner", isException: true),
            CosmeticRule(selector: ".ad", includedDomains: ["shop.com"], isException: true),
            CosmeticRule(selector: ".promo", includedDomains: ["shop.com"]),
            CosmeticRule(selector: ".promo", includedDomains: ["shop.com"], isException: true),
        ])
        #expect(output.generic.count == 1)
        #expect(output.generic.first?.action.selector == ".ad")
        #expect(output.generic.first?.trigger.unlessDomain == ["*shop.com"])
        #expect(output.specific.isEmpty)
    }

    @Test func splitsLargeSelectorGroups() {
        let rules = (0..<(CosmeticRuleGrouper.selectorsPerRule + 1)).map { CosmeticRule(selector: ".ad\($0)") }
        #expect(CosmeticRuleGrouper.group(rules).generic.count == 2)
    }
}
