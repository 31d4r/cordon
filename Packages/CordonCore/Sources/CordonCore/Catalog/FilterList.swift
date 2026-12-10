import Foundation

/// A downloadable filter list in Adblock Plus or hosts-file syntax.
public struct FilterList: Codable, Hashable, Sendable, Identifiable {
    /// Stable identifier used for cache files and saved settings. Never change a shipped id.
    public let id: String
    /// The list's own name. Proper names are not localized.
    public let name: String
    public let category: FilterListCategory
    public let url: URL
    public let isEnabledByDefault: Bool
    /// BCP 47 language identifiers. Regional lists turn on by default when one matches
    /// the user's preferred languages.
    public let languages: [String]

    public init(
        id: String,
        name: String,
        category: FilterListCategory,
        url: URL,
        isEnabledByDefault: Bool = false,
        languages: [String] = []
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.url = url
        self.isEnabledByDefault = isEnabledByDefault
        self.languages = languages
    }
}
