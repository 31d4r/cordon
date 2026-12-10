import Foundation

/// File layout inside the shared container.
///
/// ```
/// settings.json        UserSettings
/// report.json          UpdateReport from the last update
/// Lists/<id>.txt       downloaded filter list text
/// Lists/<id>.json      CachedListMetadata
/// Blockers/<bucket>.json  compiled Safari rules, read by the extensions
/// Blockers/paused      present while blocking is paused
/// ```
public struct CordonDirectories: Sendable {
    public let root: URL

    public init(root: URL) {
        self.root = root
    }

    public var lists: URL { root.appending(path: "Lists", directoryHint: .isDirectory) }
    public var blockers: URL { root.appending(path: "Blockers", directoryHint: .isDirectory) }
    public var settingsFile: URL { root.appending(path: "settings.json", directoryHint: .notDirectory) }
    public var reportFile: URL { root.appending(path: "report.json", directoryHint: .notDirectory) }

    /// The shared App Group container, or nil when the build has no App Group entitlement
    /// (for example an unsigned build).
    public static func appGroup() -> CordonDirectories? {
        AppGroup.containerURL().map(CordonDirectories.init(root:))
    }

    /// App-private fallback. The extensions can't read it, so Safari only gets placeholder
    /// rules; it exists so the app still runs in unsigned builds.
    public static func applicationSupportFallback() -> CordonDirectories {
        CordonDirectories(root: URL.applicationSupportDirectory.appending(path: "Cordon", directoryHint: .isDirectory))
    }
}
