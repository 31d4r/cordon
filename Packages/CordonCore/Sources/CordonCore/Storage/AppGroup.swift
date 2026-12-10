import Foundation

/// The App Group shared by the app and its Safari content blocker extensions.
public enum AppGroup {
    /// Must match `com.apple.security.application-groups` in every target's entitlements.
    public static let identifier = "group.com.eldartutnjic.Cordon"

    public static func containerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }
}
