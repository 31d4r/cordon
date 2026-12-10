import Foundation

/// Everything the user chooses. Saved as `settings.json` in the shared container.
public struct UserSettings: Codable, Hashable, Sendable {
    /// Bump when a change needs a migration; decoding keeps defaults for missing keys.
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var enabledListIDs: Set<String>
    /// Adblock Plus syntax, one rule per line.
    public var customRules: String
    /// Normalized domains (see ``DomainName/normalized(_:)``) where nothing is blocked.
    public var allowlist: [String]
    public var isAutomaticUpdateEnabled: Bool

    public init(
        enabledListIDs: Set<String>,
        customRules: String = "",
        allowlist: [String] = [],
        isAutomaticUpdateEnabled: Bool = true
    ) {
        self.schemaVersion = Self.currentSchemaVersion
        self.enabledListIDs = enabledListIDs
        self.customRules = customRules
        self.allowlist = allowlist
        self.isAutomaticUpdateEnabled = isAutomaticUpdateEnabled
    }

    public static func defaults(preferredLanguages: [String]) -> UserSettings {
        UserSettings(enabledListIDs: FilterListCatalog.defaultEnabledIDs(preferredLanguages: preferredLanguages))
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? Self.currentSchemaVersion
        enabledListIDs = try container.decodeIfPresent(Set<String>.self, forKey: .enabledListIDs) ?? []
        customRules = try container.decodeIfPresent(String.self, forKey: .customRules) ?? ""
        allowlist = try container.decodeIfPresent([String].self, forKey: .allowlist) ?? []
        isAutomaticUpdateEnabled = try container.decodeIfPresent(Bool.self, forKey: .isAutomaticUpdateEnabled) ?? true
    }
}
