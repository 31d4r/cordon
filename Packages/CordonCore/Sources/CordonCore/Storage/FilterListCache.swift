import Foundation

/// When and how a cached list was last downloaded.
public struct CachedListMetadata: Codable, Hashable, Sendable {
    public var fetchedAt: Date
    public var etag: String?
    public var lastModified: String?
    public var byteCount: Int

    public init(fetchedAt: Date, etag: String? = nil, lastModified: String? = nil, byteCount: Int) {
        self.fetchedAt = fetchedAt
        self.etag = etag
        self.lastModified = lastModified
        self.byteCount = byteCount
    }
}

/// Downloaded filter list text on disk, one text file and one metadata file per list.
/// The fetch date lives in the metadata file, so Cordon never reads file timestamps.
public struct FilterListCache: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public init(directories: CordonDirectories) {
        self.init(directory: directories.lists)
    }

    private func textURL(for id: String) -> URL {
        directory.appending(path: "\(id).txt", directoryHint: .notDirectory)
    }

    private func metadataFile(for id: String) -> JSONFile<CachedListMetadata> {
        JSONFile(url: directory.appending(path: "\(id).json", directoryHint: .notDirectory))
    }

    public func text(for id: String) -> String? {
        guard let data = try? Data(contentsOf: textURL(for: id)) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    public func metadata(for id: String) -> CachedListMetadata? {
        metadataFile(for: id).load()
    }

    public func store(_ data: Data, metadata: CachedListMetadata, for id: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: textURL(for: id), options: .atomic)
        try metadataFile(for: id).save(metadata)
    }

    /// Records a `304 Not Modified` answer.
    public func markFresh(_ id: String, at date: Date) throws {
        guard var metadata = metadata(for: id) else { return }
        metadata.fetchedAt = date
        try metadataFile(for: id).save(metadata)
    }

    public func removeAll() throws {
        if FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)) {
            try FileManager.default.removeItem(at: directory)
        }
    }
}
