import Foundation
import Testing
import WebKit
@testable import CordonCore

/// Compiles Cordon's output with WebKit's real content rule compiler, which is what
/// Safari uses. Catches regex syntax or field combinations Safari would reject.
@Suite("WebKit compile")
@MainActor
struct WebKitCompileTests {
    private func compile(_ rules: [ContentBlockerRule]) async throws {
        let temp = try TemporaryDirectory()
        let store = try #require(WKContentRuleListStore(url: temp.url))
        let json = try #require(String(data: JSONEncoder.cordon.encode(rules), encoding: .utf8))
        _ = try await store.compileContentRuleList(forIdentifier: "test", encodedContentRuleList: json)
    }

    @Test func representativeRulesCompile() async throws {
        let compiled = BlockerCompiler().compile(
            sources: [FilterListSource(
                list: FilterList(id: "sample", name: "Sample", category: .ads, url: URL(filePath: "/dev/null")),
                text: """
                ||ads.example.com^
                ||tracker.net^$third-party,script,image,domain=news.com|~sports.news.com
                /banner/*/ad.$~third-party
                |https://pop.example/|$popup
                ||cdn.example.com/a+b?(c)[d]{e}$xmlhttprequest,websocket,ping,subdocument,font,media,stylesheet,other
                /AdBanner/ad$match-case
                @@||good.example^$document
                @@||cdn.example.com/player.js$script
                ##.ad-banner
                ###sidebar-ad
                example.com,~shop.example.com##div.sponsored
                example.com##article:has(.sponsored)
                ~news.com##.generic-ad
                example.com#@#.ad-banner
                0.0.0.0 hosts-entry.example
                """
            )],
            customRules: "||mine.example^",
            allowlist: ["allowed.example"]
        )
        for bucket in BlockerBucket.allCases {
            let rules = try #require(compiled.rules[bucket])
            try await compile(rules.isEmpty ? [.placeholder] : rules)
        }
    }

    @Test func placeholderCompiles() async throws {
        try await compile([.placeholder])
    }
}
