import Testing
@testable import CordonCore

@Suite("Filter parser")
struct FilterParserTests {
    let parser = FilterParser()

    private func network(_ line: String) -> NetworkRule? {
        guard case .rule(.network(let rule)) = parser.parseLine(line) else { return nil }
        return rule
    }

    private func cosmetic(_ line: String) -> CosmeticRule? {
        guard case .rule(.cosmetic(let rule)) = parser.parseLine(line) else { return nil }
        return rule
    }

    @Test("Comments, headers and blank lines are ignored", arguments: ["", "   ", "! comment", "[Adblock Plus 2.0]", "# hosts comment", "####"])
    func ignoresNonRules(_ line: String) {
        #expect(parser.parseLine(line) == .ignored)
    }

    @Test func domainAnchorRule() throws {
        let rule = try #require(network("||ads.example.com^"))
        #expect(rule.pattern == "||ads.example.com^")
        #expect(rule.isException == false)
        #expect(rule.resourceTypes.isEmpty)
    }

    @Test func exceptionRule() throws {
        let rule = try #require(network("@@||example.com/ads.js$script"))
        #expect(rule.isException)
        #expect(rule.pattern == "||example.com/ads.js")
        #expect(rule.resourceTypes == [.script])
    }

    @Test func partyAndDomainOptions() throws {
        let rule = try #require(network("||tracker.net^$third-party,domain=news.com|~sports.news.com"))
        #expect(rule.party == .thirdParty)
        #expect(rule.includedDomains == ["news.com"])
        #expect(rule.excludedDomains == ["sports.news.com"])

        let firstParty = try #require(network("/banner.$~third-party"))
        #expect(firstParty.party == .firstParty)
        #expect(try #require(network("||a.com^$3p")).party == .thirdParty)
    }

    @Test func resourceTypeOptions() throws {
        let rule = try #require(network("||cdn.com^$image,stylesheet,xmlhttprequest,subdocument,ping"))
        #expect(rule.resourceTypes == [.image, .styleSheet, .fetch, .childDocument, .ping])
    }

    @Test func negatedResourceTypes() throws {
        let rule = try #require(network("||cdn.com^$~script,~image"))
        #expect(rule.resourceTypes == ResourceType.negationBase.subtracting([.script, .image]))
    }

    @Test func documentExceptionIsDocumentWide() throws {
        let rule = try #require(network("@@||shop.example^$document"))
        #expect(rule.isDocumentWide)
    }

    @Test func matchCase() throws {
        #expect(try #require(network("/AdBanner/ad$match-case")).isCaseSensitive)
    }

    @Test(
        "Rules Safari can't express are unsupported",
        arguments: [
            "||example.com^$redirect=noopjs",
            "||example.com^$removeparam=utm_source",
            "||example.com^$csp=script-src 'none'",
            "/^https?:\\/\\/ads\\./",
            "example.com##+js(abort-on-property-read, ads)",
            "example.com#?#.ad:has-text(Sponsored)",
            "example.com#$#.ad { display: none !important; }",
            "example.com##.ad:style(opacity: 0)",
            "example.com$$script[data-ad]",
            "||example.com^$object",
            "@@||example.com^$elemhide",
            "*",
            "example.*##.ad",
        ]
    )
    func unsupported(_ line: String) {
        #expect(parser.parseLine(line) == .unsupported)
    }

    @Test func genericElementHiding() throws {
        let rule = try #require(cosmetic("##.ad-banner"))
        #expect(rule.selector == ".ad-banner")
        #expect(rule.includedDomains.isEmpty)
        #expect(rule.isException == false)
        #expect(try #require(cosmetic("###sidebar-ad")).selector == "#sidebar-ad")
    }

    @Test func domainElementHidingAndException() throws {
        let rule = try #require(cosmetic("example.com,~shop.example.com##div.sponsored"))
        #expect(rule.includedDomains == ["example.com"])
        #expect(rule.excludedDomains == ["shop.example.com"])

        let exception = try #require(cosmetic("example.com#@#.ad-banner"))
        #expect(exception.isException)
    }

    @Test func nativeHasSelectorIsKept() throws {
        #expect(try #require(cosmetic("example.com##article:has(.sponsored)")).selector == "article:has(.sponsored)")
    }

    @Test func hostsFileEntries() throws {
        #expect(try #require(network("0.0.0.0 ads.example.com")).pattern == "||ads.example.com^")
        #expect(try #require(network("127.0.0.1\ttracker.net # comment")).pattern == "||tracker.net^")
        #expect(parser.parseLine("127.0.0.1 localhost") == .ignored)
        #expect(parser.parseLine("::1 ip6-localhost") == .ignored)
    }

    @Test func badfilterRemovesMatchingRule() {
        let parsed = parser.parse("""
        ||ads.example.com^
        ||keep.example.com^
        ||ads.example.com^$badfilter
        """)
        #expect(parsed.rules == [.network(NetworkRule(pattern: "||keep.example.com^"))])
    }

    @Test func parseCountsUnsupportedLines() {
        let parsed = parser.parse("! Title\r\n||a.com^\r\nexample.com##+js(nowebrtc)\r\n##.ad\n")
        #expect(parsed.rules.count == 2)
        #expect(parsed.unsupportedCount == 1)
    }
}
