import Foundation

/// Reads and writes the compiled Safari rule lists that the extensions serve.
///
/// Pausing doesn't touch the compiled lists: the extensions check the paused flag and
/// serve ``ContentBlockerRule/placeholder`` instead, so resuming needs no recompile.
public struct BlockerStore: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public init(directories: CordonDirectories) {
        self.init(directory: directories.blockers)
    }

    /// JSON for a list containing only the placeholder rule.
    public static let placeholderData: Data = {
        (try? JSONEncoder.cordon.encode([ContentBlockerRule.placeholder])) ?? Data("[]".utf8)
    }()

    public func ruleListURL(for bucket: BlockerBucket) -> URL {
        directory.appending(path: bucket.fileName, directoryHint: .notDirectory)
    }

    var placeholderURL: URL { directory.appending(path: "placeholder.json", directoryHint: .notDirectory) }
    var pausedFlagURL: URL { directory.appending(path: "paused", directoryHint: .notDirectory) }

    public var isPaused: Bool {
        FileManager.default.fileExists(atPath: pausedFlagURL.path(percentEncoded: false))
    }

    public func setPaused(_ isPaused: Bool) throws {
        try prepare()
        if isPaused {
            try Data().write(to: pausedFlagURL, options: .atomic)
        } else if self.isPaused {
            try FileManager.default.removeItem(at: pausedFlagURL)
        }
    }

    /// Creates the directory and the placeholder file.
    public func prepare() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if !FileManager.default.fileExists(atPath: placeholderURL.path(percentEncoded: false)) {
            try Self.placeholderData.write(to: placeholderURL, options: .atomic)
        }
    }

    /// Writes every bucket. An empty bucket gets the placeholder, because Safari rejects
    /// an empty rule array.
    public func write(_ compiled: CompiledBlockers) throws {
        try prepare()
        let encoder = JSONEncoder.cordon
        for bucket in BlockerBucket.allCases {
            let rules = compiled.rules[bucket] ?? []
            let data = rules.isEmpty ? Self.placeholderData : try encoder.encode(rules)
            try data.write(to: ruleListURL(for: bucket), options: .atomic)
        }
    }

    /// The file an extension should hand to Safari right now: the placeholder while
    /// paused or before the first compile, otherwise the compiled list.
    public func activeRuleListURL(for bucket: BlockerBucket) -> URL? {
        let compiled = ruleListURL(for: bucket)
        if !isPaused, FileManager.default.fileExists(atPath: compiled.path(percentEncoded: false)) {
            return compiled
        }
        return FileManager.default.fileExists(atPath: placeholderURL.path(percentEncoded: false)) ? placeholderURL : nil
    }

    public func rules(for bucket: BlockerBucket) throws -> [ContentBlockerRule] {
        let data = try Data(contentsOf: ruleListURL(for: bucket))
        return try JSONDecoder.cordon.decode([ContentBlockerRule].self, from: data)
    }
}
