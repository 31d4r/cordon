import Foundation

/// Sends one HTTP request. Injected so tests never touch the network.
public typealias HTTPTransport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

public enum FilterListDownloadError: Error, Hashable, Sendable {
    case httpStatus(Int)
    case tooLarge
    case notText
}

/// Downloads filter lists with conditional requests, so unchanged lists cost one round trip.
public struct FilterListDownloader: Sendable {
    /// The largest list Cordon accepts. The biggest catalog lists are a few MB.
    public static let maximumByteCount = 30 * 1024 * 1024

    public enum Outcome: Sendable {
        case downloaded(Data, etag: String?, lastModified: String?)
        case notModified
    }

    private let transport: HTTPTransport

    public init(transport: @escaping HTTPTransport = { request in try await URLSession.shared.data(for: request) }) {
        self.transport = transport
    }

    public func download(_ list: FilterList, cached: CachedListMetadata?) async throws -> Outcome {
        var request = URLRequest(url: list.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 60)
        request.setValue("text/plain", forHTTPHeaderField: "Accept")
        if let cached {
            if let etag = cached.etag {
                request.setValue(etag, forHTTPHeaderField: "If-None-Match")
            }
            if let lastModified = cached.lastModified {
                request.setValue(lastModified, forHTTPHeaderField: "If-Modified-Since")
            }
        }

        let (data, response) = try await transport(request)
        let http = response as? HTTPURLResponse
        let status = http?.statusCode ?? 200
        if status == 304, cached != nil {
            return .notModified
        }
        guard (200..<300).contains(status) else { throw FilterListDownloadError.httpStatus(status) }
        guard data.count <= Self.maximumByteCount else { throw FilterListDownloadError.tooLarge }
        guard String(data: data.prefix(4_096), encoding: .utf8) != nil || String(data: data, encoding: .utf8) != nil else {
            throw FilterListDownloadError.notText
        }
        return .downloaded(
            data,
            etag: http?.value(forHTTPHeaderField: "ETag"),
            lastModified: http?.value(forHTTPHeaderField: "Last-Modified")
        )
    }
}
