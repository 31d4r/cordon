import CordonCore
import SwiftUI

/// Regional filter lists: suggestions for the languages the user reads, then everything
/// else alphabetically, with search.
struct LanguageListsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @State private var query = ""

    private var regional: [FilterList] { FilterListCatalog.lists(in: .regional) }

    private var suggested: [FilterList] {
        let preferences = LanguageSuggestions.preferredLanguages()
        return sorted(regional.filter { LanguageSuggestions.matches($0, preferredLanguages: preferences) })
    }

    private var others: [FilterList] {
        let suggestedIDs = Set(suggested.map(\.id))
        return sorted(regional.filter { !suggestedIDs.contains($0.id) })
    }

    private var results: [FilterList] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return sorted(regional.filter { $0.name.localizedStandardContains(trimmed) })
    }

    var body: some View {
        List {
            if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    ForEach(results) { FilterListToggleRow(list: $0) }
                }
            } else {
                if !suggested.isEmpty {
                    Section("Suggested") {
                        ForEach(suggested) { FilterListToggleRow(list: $0) }
                    }
                }
                if suggested.isEmpty {
                    Section {
                        ForEach(others) { FilterListToggleRow(list: $0) }
                    }
                } else {
                    Section("All Languages") {
                        ForEach(others) { FilterListToggleRow(list: $0) }
                    }
                }
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("Languages"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .searchable(text: $query, prompt: "Search Languages")
        .toolbar {
            if model.isUpdating {
                ToolbarItem(placement: .primaryAction) {
                    ProgressView()
                        .accessibilityLabel("Updating filter lists…")
                }
            }
        }
    }

    private func sorted(_ lists: [FilterList]) -> [FilterList] {
        lists.sorted { $0.name.compare($1.name, locale: locale) == .orderedAscending }
    }
}

/// Picks regional lists for the languages and region set on the device.
enum LanguageSuggestions {
    /// The device's preferred languages, plus each of them with the device region appended
    /// when it has none, so region-specific lists such as IndianList (en-IN) can match.
    static func preferredLanguages(preferred: [String] = Locale.preferredLanguages, region: Locale.Region? = Locale.current.region) -> [String] {
        var result = preferred
        if let region {
            for identifier in preferred {
                let language = Locale.Language(identifier: identifier)
                if language.region == nil, let code = language.languageCode?.identifier {
                    result.append("\(code)-\(region.identifier)")
                }
            }
        }
        return result
    }

    /// Same rule as the catalog's defaults: a list language without a region matches any
    /// region of that language; one with a region needs the same language and region.
    static func matches(_ list: FilterList, preferredLanguages: [String]) -> Bool {
        list.languages.contains { listLanguage in
            let wanted = Locale.Language(identifier: listLanguage)
            guard let wantedCode = wanted.languageCode else { return false }
            return preferredLanguages.contains { preferred in
                let language = Locale.Language(identifier: preferred)
                guard language.languageCode == wantedCode else { return false }
                guard let wantedRegion = wanted.region else { return true }
                return language.region == wantedRegion
            }
        }
    }
}
