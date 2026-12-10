import Foundation
import Testing
@testable import CordonCore

@Suite("Blocker store")
struct BlockerStoreTests {
    @Test func writesEveryBucketAndPlaceholderForEmptyOnes() throws {
        let temp = try TemporaryDirectory()
        let store = BlockerStore(directory: temp.url)
        let compiled = BlockerCompiler().compile(
            sources: [FilterListSource(list: try #require(FilterListCatalog.list(id: "easylist")), text: "||ads.com^")],
            customRules: "",
            allowlist: []
        )
        try store.write(compiled)
        #expect(try store.rules(for: .ads).count == 1)
        #expect(try store.rules(for: .annoyances) == [ContentBlockerRule.placeholder])
        #expect(store.activeRuleListURL(for: .ads) == store.ruleListURL(for: .ads))
    }

    @Test func pauseServesPlaceholderAndResumeRestores() throws {
        let temp = try TemporaryDirectory()
        let store = BlockerStore(directory: temp.url)
        try store.write(BlockerCompiler().compile(sources: [], customRules: "||mine.com^", allowlist: []))

        try store.setPaused(true)
        #expect(store.isPaused)
        for bucket in BlockerBucket.allCases {
            let url = try #require(store.activeRuleListURL(for: bucket))
            let rules = try JSONDecoder().decode([ContentBlockerRule].self, from: Data(contentsOf: url))
            #expect(rules == [ContentBlockerRule.placeholder])
        }

        try store.setPaused(false)
        #expect(store.isPaused == false)
        #expect(store.activeRuleListURL(for: .custom) == store.ruleListURL(for: .custom))
        #expect(try store.rules(for: .custom).count == 1)
    }

    @Test func beforeFirstCompileServesPlaceholder() throws {
        let temp = try TemporaryDirectory()
        let store = BlockerStore(directory: temp.url)
        #expect(store.activeRuleListURL(for: .ads) == nil)
        try store.prepare()
        #expect(store.activeRuleListURL(for: .ads) == store.placeholderURL)
    }

    @Test func placeholderIsValidSafariJSON() throws {
        let json = try #require(String(data: BlockerStore.placeholderData, encoding: .utf8))
        #expect(json == #"[{"action":{"type":"block"},"trigger":{"url-filter":"^cordon-placeholder-never-matches:"}}]"#)
    }
}
