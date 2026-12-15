import CordonCore
import SwiftUI

/// Filter Lists: the four categories with real decisions, then one row that opens the
/// language lists. Plain rows with a name and a toggle; sources live in Filter List Credits.
struct FilterListsView: View {
    @Environment(\.locale) private var locale
    @Environment(AppModel.self) private var model

    private static let topCategories: [FilterListCategory] = [.ads, .privacy, .annoyances, .security]

    var body: some View {
        List {
            ForEach(Self.topCategories) { category in
                Section {
                    ForEach(FilterListCatalog.lists(in: category)) { list in
                        FilterListToggleRow(list: list)
                    }
                } header: {
                    Text(category.title)
                } footer: {
                    if category == .annoyances {
                        Text("May break some websites.")
                    }
                }
            }

            Section {
                NavigationLink {
                    LanguageListsView()
                } label: {
                    LabeledContent {
                        Text(languagesValue)
                            .foregroundStyle(Color(.secondaryText))
                    } label: {
                        Text("Languages")
                    }
                }
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("Filter Lists"))
        .toolbar {
            if model.isUpdating {
                ToolbarItem(placement: .primaryAction) {
                    ProgressView()
                        .accessibilityLabel("Updating filter lists…")
                }
            }
        }
    }

    private var languagesValue: String {
        let count = FilterListCatalog.lists(in: .regional).filter(model.isListEnabled).count
        return count == 0 ? locale.localized("None") : locale.localized("\(count) on")
    }
}

/// One filter list: its name and a trailing toggle.
struct FilterListToggleRow: View {
    let list: FilterList
    @Environment(AppModel.self) private var model

    var body: some View {
        Toggle(isOn: binding) {
            Text(verbatim: list.name)
        }
    }

    private var binding: Binding<Bool> {
        Binding {
            model.isListEnabled(list)
        } set: { isEnabled in
            model.setList(list, isEnabled: isEnabled)
        }
    }
}
