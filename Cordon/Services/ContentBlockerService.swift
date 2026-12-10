import CordonCore
import SafariServices

/// Talks to Safari about the Cordon content blocker extensions.
struct ContentBlockerService: Sendable {
    let appBundleIdentifier: String

    func identifier(for bucket: BlockerBucket) -> String {
        bucket.extensionIdentifier(appBundleIdentifier: appBundleIdentifier)
    }

    /// Asks Safari to load the blocker's rules again. Returns false if Safari refused,
    /// for example when the rule list didn't compile or the extension isn't installed.
    func reload(_ bucket: BlockerBucket) async -> Bool {
        do {
            try await SFContentBlockerManager.reloadContentBlocker(withIdentifier: identifier(for: bucket))
            return true
        } catch {
            return false
        }
    }

    /// Nil when Safari can't tell, for example in an unsigned build.
    func isEnabled(_ bucket: BlockerBucket) async -> Bool? {
        do {
            return try await SFContentBlockerManager.stateOfContentBlocker(withIdentifier: identifier(for: bucket)).isEnabled
        } catch {
            return nil
        }
    }

    #if os(macOS)
    /// Opens Safari's Extensions settings with the blocker selected.
    func showSafariSettings(for bucket: BlockerBucket) async {
        try? await SFSafariApplication.showPreferencesForExtension(withIdentifier: identifier(for: bucket))
    }
    #endif
}
