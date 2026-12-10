import Foundation
import Testing
@testable import CordonCore

@Suite("Blocker compiler")
struct BlockerCompilerTests {
    private func source(_ id: String, _ category: FilterListCategory, _ text: String) -> FilterListSource {
        FilterListSource(
            list: FilterList(id: id, name: id, category: category, url: URL(filePath: "/dev/null")),
            text: text
        )
    }

    @Test func listsGoToTheirCategoryBucket() {
        let compiled = BlockerCompiler().compile(
            sources: [
                source("ads", .ads, "||ads.com^"),
                source("privacy", .privacy, "||tracker.com^"),
                source("regional", .regional, "||regional-ads.de^"),
            ],
            customRules: "",
            allowlist: []
        )
        #expect(compiled.rules[.ads]?.count == 1)
        #expect(compiled.rules[.privacy]?.count == 1)
        #expect(compiled.rules[.custom]?.count == 1)
        #expect(compiled.rules[.annoyances]?.isEmpty == true)
        #expect(compiled.reports[.ads]?.listIDs == ["ads"])
    }

    @Test func orderIsBlocksThenHidingThenExceptions() throws {
        let compiled = BlockerCompiler().compile(
            sources: [source("ads", .ads, "@@||good.com^\n##.ad\n||bad.com^")],
            customRules: "",
            allowlist: ["safe.org"]
        )
        let types = try #require(compiled.rules[.ads]).map(\.action.type)
        #expect(types == [.block, .cssDisplayNone, .ignorePreviousRules, .ignorePreviousRules])
    }

    @Test func dedupesAcrossLists() {
        let compiled = BlockerCompiler().compile(
            sources: [
                source("one", .ads, "||ads.com^\n||ads.com^"),
                source("two", .ads, "||ads.com^\n0.0.0.0 ads.com\n||other.com^"),
            ],
            customRules: "",
            allowlist: []
        )
        #expect(compiled.rules[.ads]?.count == 2)
        #expect(compiled.reports[.ads]?.duplicateCount == 3)
    }

    @Test func splitsUnderTheLimitAndKeepsExceptions() throws {
        let blocks = (0..<300).map { "||ads\($0).com^" }.joined(separator: "\n")
        let compiled = BlockerCompiler(ruleLimit: 100).compile(
            sources: [source("big", .ads, blocks + "\n@@||ads1.com^")],
            customRules: "",
            allowlist: ["safe.org"]
        )
        let rules = try #require(compiled.rules[.ads])
        #expect(rules.count == 100)
        #expect(rules.suffix(2).allSatisfy { $0.action.type == .ignorePreviousRules })
        #expect(compiled.reports[.ads]?.droppedCount == 202)
        // Earlier rules win.
        #expect(rules.first?.trigger.urlFilter.contains("ads0") == true)
    }

    @Test func realisticBucketsStayBelowSafariLimit() {
        let huge = (0..<160_000).map { "||host\($0).example^" }.joined(separator: "\n")
        let compiled = BlockerCompiler().compile(
            sources: [source("huge", .security, huge)],
            customRules: "",
            allowlist: []
        )
        for bucket in BlockerBucket.allCases {
            #expect((compiled.rules[bucket]?.count ?? 0) < BlockerCompiler.safariRuleLimit)
        }
        #expect(compiled.reports[.security]?.droppedCount == 160_000 - BlockerCompiler.defaultRuleLimit)
    }

    @Test func allowlistIsAppendedToEveryBucket() throws {
        let compiled = BlockerCompiler().compile(
            sources: [source("ads", .ads, "||ads.com^")],
            customRules: "",
            allowlist: ["example.com", "example.com", "news.org"]
        )
        for bucket in BlockerBucket.allCases {
            let last = try #require(compiled.rules[bucket]?.last)
            #expect(last.action.type == .ignorePreviousRules)
            #expect(last.trigger.ifDomain == ["*example.com", "*news.org"])
            #expect(last.trigger.urlFilter == ".*")
        }
    }

    @Test func customRulesGoToCustomBucketFirst() throws {
        let compiled = BlockerCompiler(ruleLimit: 2).compile(
            sources: [source("regional", .regional, "||r1.de^\n||r2.de^")],
            customRules: "||mine.com^\nexample.com##.promo\nexample.com##+js(nope)",
            allowlist: []
        )
        let rules = try #require(compiled.rules[.custom])
        #expect(rules.count == 2)
        #expect(rules.first?.trigger.urlFilter.contains("mine") == true)
        #expect(compiled.customRules == CustomRulesReport(acceptedCount: 2, unsupportedCount: 1))
    }

    @Test func customExceptionsApplyToEveryBucket() throws {
        let compiled = BlockerCompiler().compile(
            sources: [source("ads", .ads, "||ads.com^"), source("privacy", .privacy, "||t.com^")],
            customRules: "@@||ads.com^$document",
            allowlist: []
        )
        for bucket in BlockerBucket.allCases {
            let last = try #require(compiled.rules[bucket]?.last)
            #expect(last.trigger.ifDomain == ["*ads.com"])
            #expect(last.action.type == .ignorePreviousRules)
        }
    }

    @Test func invalidAllowlistEntriesAreSkipped() {
        #expect(BlockerCompiler.allowlistRules(for: ["", "Bad Domain", "ok.com"]).first?.trigger.ifDomain == ["*ok.com"])
        #expect(BlockerCompiler.allowlistRules(for: []).isEmpty)
    }
}
