import Foundation
import Testing
@testable import CordonCore

@Suite("Catalog and settings")
struct CatalogAndSettingsTests {
    @Test func extensionIdentifiersHaveOneSegmentAfterTheAppID() {
        let appID = "com.eldartutnjic.Cordon"
        for bucket in BlockerBucket.allCases {
            let identifier = bucket.extensionIdentifier(appBundleIdentifier: appID)
            let suffix = String(identifier.dropFirst(appID.count))
            #expect(suffix == ".\(bucket.extensionSuffix)")
            #expect(!bucket.extensionSuffix.contains("."))
        }
    }

    @Test func catalogIDsAreUniqueAndHTTPS() {
        let ids = FilterListCatalog.all.map(\.id)
        #expect(Set(ids).count == ids.count)
        #expect(FilterListCatalog.all.allSatisfy { $0.url.scheme == "https" })
    }

    @Test func everyCategoryHasLists() {
        for category in FilterListCategory.allCases {
            #expect(!FilterListCatalog.lists(in: category).isEmpty)
        }
    }

    @Test func regionalDefaultsFollowPreferredLanguages() {
        let german = FilterListCatalog.defaultEnabledIDs(preferredLanguages: ["de-AT", "en-US"])
        #expect(german.contains("regional-de"))
        #expect(german.contains("easylist"))
        #expect(!german.contains("regional-fr"))
        #expect(!german.contains("regional-in"))

        let indianEnglish = FilterListCatalog.defaultEnabledIDs(preferredLanguages: ["en-IN"])
        #expect(indianEnglish.contains("regional-in"))
        #expect(FilterListCatalog.defaultEnabledIDs(preferredLanguages: ["sr-Latn-RS"]).contains("regional-sr-hr"))
    }

    @Test func settingsRoundTripAndTolerateMissingKeys() throws {
        let temp = try TemporaryDirectory()
        let file = JSONFile<UserSettings>(url: temp.url.appending(path: "settings.json"))
        let settings = UserSettings(enabledListIDs: ["easylist"], customRules: "||a.com^", allowlist: ["b.com"], isAutomaticUpdateEnabled: false)
        try file.save(settings)
        #expect(file.load() == settings)

        try Data(#"{"enabledListIDs":["easylist"]}"#.utf8).write(to: file.url)
        let partial = try #require(file.load())
        #expect(partial.isAutomaticUpdateEnabled)
        #expect(partial.allowlist.isEmpty)
        #expect(partial.schemaVersion == UserSettings.currentSchemaVersion)
    }

    @Test("Domain normalization", arguments: [
        ("example.com", "example.com"),
        ("https://www.Example.com/path?q=1", "example.com"),
        ("  news.example.org:8080 ", "news.example.org"),
        ("*.ads.net", "ads.net"),
    ])
    func normalizesDomains(_ input: String, _ expected: String) {
        #expect(DomainName.normalized(input) == expected)
    }

    @Test("Invalid domains", arguments: ["", "localhost", "exa mple.com", "bücher.de", "-bad.com", "a..b"])
    func rejectsInvalidDomains(_ input: String) {
        #expect(DomainName.normalized(input) == nil)
    }

    @Test func textColorsMeetContrast() {
        for surface in BrandPalette.lightSurfaces {
            #expect(BrandPalette.accentLight.contrastRatio(with: surface) >= 4.5)
            #expect(BrandPalette.secondaryTextLight.contrastRatio(with: surface) >= 4.5)
        }
        for surface in BrandPalette.darkSurfaces {
            #expect(BrandPalette.accentDark.contrastRatio(with: surface) >= 4.5)
            #expect(BrandPalette.secondaryTextDark.contrastRatio(with: surface) >= 4.5)
        }
    }
}
