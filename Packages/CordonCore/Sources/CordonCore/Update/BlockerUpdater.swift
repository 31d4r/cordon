import Foundation

/// Downloads what's needed, compiles every bucket and writes the Safari rule lists.
///
/// An actor so the heavy parsing and conversion never run on the main actor, and two
/// updates never write the same files at once.
public actor BlockerUpdater {
    public enum DownloadPolicy: Sendable, Hashable {
        /// Download every enabled list ("Update Now").
        case always
        /// Download lists whose cached copy is older than the given number of seconds.
        case ifOlderThan(TimeInterval)
        /// Only download lists that have never been downloaded. Used after settings change.
        case onlyMissing
    }

    /// How old a cached list may be before automatic updates download it again.
    public static let automaticRefreshInterval: TimeInterval = 24 * 60 * 60

    private let cache: FilterListCache
    private let store: BlockerStore
    private let downloader: FilterListDownloader
    private let compiler: BlockerCompiler
    private let catalog: [FilterList]
    private let now: @Sendable () -> Date

    public init(
        directories: CordonDirectories,
        downloader: FilterListDownloader = FilterListDownloader(),
        compiler: BlockerCompiler = BlockerCompiler(),
        catalog: [FilterList] = FilterListCatalog.all,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.cache = FilterListCache(directories: directories)
        self.store = BlockerStore(directories: directories)
        self.downloader = downloader
        self.compiler = compiler
        self.catalog = catalog
        self.now = now
    }

    public func update(settings: UserSettings, policy: DownloadPolicy) async throws -> UpdateReport {
        let lists = catalog.filter { settings.enabledListIDs.contains($0.id) }
        let date = now()
        let pending = lists.compactMap { list -> (FilterList, CachedListMetadata?)? in
            let metadata = cache.metadata(for: list.id)
            return needsDownload(metadata, policy: policy, now: date) ? (list, metadata) : nil
        }

        let downloader = self.downloader
        let results = await withTaskGroup(of: DownloadResult.self, returning: [DownloadResult].self) { group in
            for (list, metadata) in pending {
                group.addTask {
                    do {
                        return DownloadResult(listID: list.id, outcome: try await downloader.download(list, cached: metadata))
                    } catch {
                        return DownloadResult(listID: list.id, outcome: nil)
                    }
                }
            }
            var collected: [DownloadResult] = []
            while let result = await group.next() {
                collected.append(result)
            }
            return collected
        }

        var failed: [String] = []
        for result in results {
            switch result.outcome {
            case .downloaded(let data, let etag, let lastModified):
                let metadata = CachedListMetadata(fetchedAt: date, etag: etag, lastModified: lastModified, byteCount: data.count)
                do {
                    try cache.store(data, metadata: metadata, for: result.listID)
                } catch {
                    failed.append(result.listID)
                }
            case .notModified:
                try? cache.markFresh(result.listID, at: date)
            case nil:
                failed.append(result.listID)
            }
        }

        var sources: [FilterListSource] = []
        var missing: [String] = []
        for list in lists {
            if let text = cache.text(for: list.id) {
                sources.append(FilterListSource(list: list, text: text))
            } else {
                missing.append(list.id)
            }
        }

        let compiled = compiler.compile(sources: sources, customRules: settings.customRules, allowlist: settings.allowlist)
        try store.write(compiled)
        return UpdateReport(
            date: date,
            buckets: compiled.reports,
            customRules: compiled.customRules,
            failedListIDs: failed.sorted(),
            missingListIDs: missing
        )
    }

    private func needsDownload(_ metadata: CachedListMetadata?, policy: DownloadPolicy, now: Date) -> Bool {
        guard let metadata else { return true }
        switch policy {
        case .always: return true
        case .ifOlderThan(let interval): return now.timeIntervalSince(metadata.fetchedAt) >= interval
        case .onlyMissing: return false
        }
    }
}

/// One list's download result. A nil outcome means the download failed; the cause isn't
/// shown to the user, so it isn't kept.
///
/// A plain struct on purpose: with Swift 6.3.2 (Xcode 26.5), a task group of
/// `(String, Result<Outcome, Error>)` tuples returned no results in Release builds and then
/// crashed. Check Release builds before changing this shape.
private struct DownloadResult: Sendable {
    let listID: String
    let outcome: FilterListDownloader.Outcome?
}
