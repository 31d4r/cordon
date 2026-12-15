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
    /// The iOS Simulator has no usable content blocker loader, so this returns true
    /// without calling Safari.
    #if targetEnvironment(simulator)
    func reload(_: BlockerBucket) async -> Bool {
        true
    }
    #else
    func reload(_ bucket: BlockerBucket) async -> Bool {
        do {
            try await SFContentBlockerManager.reloadContentBlocker(withIdentifier: identifier(for: bucket))
            return true
        } catch {
            return false
        }
    }
    #endif

    /// Nil when Safari can't tell, for example in an unsigned build.
    /// The iOS Simulator has no usable content blocker loader, so this returns nil.
    #if targetEnvironment(simulator)
    func isEnabled(_: BlockerBucket) async -> Bool? {
        nil
    }
    #else
    func isEnabled(_ bucket: BlockerBucket) async -> Bool? {
        do {
            return try await SFContentBlockerManager.stateOfContentBlocker(withIdentifier: identifier(for: bucket)).isEnabled
        } catch {
            return nil
        }
    }
    #endif

    #if os(macOS)
    /// Opens Safari's Extensions settings with the blocker selected. Returns false if Safari
    /// couldn't do it, for example when the extension isn't installed or Safari is missing.
    @MainActor
    func openSafariExtensionSettings(for buckets: [BlockerBucket]) async -> Bool {
        guard let bucket = buckets.first else { return false }
        do {
            try await SFSafariApplication.showPreferencesForExtension(withIdentifier: identifier(for: bucket))
            return true
        } catch {
            return false
        }
    }
    #else
    /// Opens Settings at Safari's Extensions. With one blocker it opens that blocker's page;
    /// with several it opens the list and highlights them. Public API since iOS 26.2.
    @available(iOS 26.2, *)
    @MainActor
    func openSafariExtensionSettings(for buckets: [BlockerBucket]) async -> Bool {
        guard !buckets.isEmpty else { return false }
        do {
            try await SFSafariSettings.openExtensionsSettings(forIdentifiers: buckets.map(identifier(for:)))
            return true
        } catch {
            return false
        }
    }
    #endif
}
