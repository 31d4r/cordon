import Foundation
import Testing
@testable import CordonCore

@Suite("Blocker updater")
struct BlockerUpdaterTests {
    private let list = FilterList(id: "test", name: "Test", category: .ads, url: URL(string: "https://lists.example/test.txt")!)
    private let broken = FilterList(id: "broken", name: "Broken", category: .privacy, url: URL(string: "https://lists.example/broken.txt")!)

    private func response(_ url: URL?, status: Int, headers: [String: String] = [:]) -> HTTPURLResponse {
        HTTPURLResponse(url: url ?? URL(string: "https://lists.example")!, statusCode: status, httpVersion: nil, headerFields: headers)!
    }

    @Test func downloadsCompilesAndReportsFailures() async throws {
        let temp = try TemporaryDirectory()
        let directories = CordonDirectories(root: temp.url)
        let downloader = FilterListDownloader { request in
            if request.url?.lastPathComponent == "broken.txt" {
                return (Data(), response(request.url, status: 500))
            }
            return (Data("||ads.com^\n##.ad".utf8), response(request.url, status: 200, headers: ["ETag": "\"v1\""]))
        }
        let updater = BlockerUpdater(directories: directories, downloader: downloader, catalog: [list, broken])
        let settings = UserSettings(enabledListIDs: ["test", "broken"], customRules: "||mine.com^", allowlist: ["safe.org"])

        let report = try await updater.update(settings: settings, policy: .always)
        #expect(report.failedListIDs == ["broken"])
        #expect(report.missingListIDs == ["broken"])
        #expect(report.buckets[.ads]?.ruleCount == 3)
        #expect(report.customRules.acceptedCount == 1)
        #expect(FilterListCache(directories: directories).metadata(for: "test")?.etag == "\"v1\"")
        #expect(try BlockerStore(directories: directories).rules(for: .ads).count == 3)
    }

    @Test func sendsConditionalHeadersAndKeepsCacheOnNotModified() async throws {
        let temp = try TemporaryDirectory()
        let directories = CordonDirectories(root: temp.url)
        let cache = FilterListCache(directories: directories)
        try cache.store(Data("||cached.com^".utf8), metadata: CachedListMetadata(fetchedAt: .distantPast, etag: "\"v1\"", byteCount: 13), for: "test")

        let downloader = FilterListDownloader { request in
            #expect(request.value(forHTTPHeaderField: "If-None-Match") == "\"v1\"")
            return (Data(), response(request.url, status: 304))
        }
        let now = Date(timeIntervalSince1970: 1_000_000)
        let updater = BlockerUpdater(directories: directories, downloader: downloader, catalog: [list], now: { now })
        let report = try await updater.update(settings: UserSettings(enabledListIDs: ["test"]), policy: .ifOlderThan(60))
        #expect(report.failedListIDs.isEmpty)
        #expect(cache.metadata(for: "test")?.fetchedAt == now)
        #expect(try BlockerStore(directories: directories).rules(for: .ads).first?.trigger.urlFilter.contains("cached") == true)
    }

    @Test func onlyMissingSkipsCachedLists() async throws {
        let temp = try TemporaryDirectory()
        let directories = CordonDirectories(root: temp.url)
        try FilterListCache(directories: directories).store(
            Data("||cached.com^".utf8),
            metadata: CachedListMetadata(fetchedAt: .distantPast, byteCount: 13),
            for: "test"
        )
        let downloader = FilterListDownloader { request in
            Issue.record("Unexpected download of \(request.url?.absoluteString ?? "")")
            return (Data(), response(request.url, status: 500))
        }
        let updater = BlockerUpdater(directories: directories, downloader: downloader, catalog: [list])
        let report = try await updater.update(settings: UserSettings(enabledListIDs: ["test"]), policy: .onlyMissing)
        #expect(report.buckets[.ads]?.ruleCount == 1)
    }

    @Test func rejectsOversizedLists() async throws {
        let downloader = FilterListDownloader { request in
            (Data(count: FilterListDownloader.maximumByteCount + 1), response(request.url, status: 200))
        }
        await #expect(throws: FilterListDownloadError.tooLarge) {
            try await downloader.download(list, cached: nil)
        }
    }
}
