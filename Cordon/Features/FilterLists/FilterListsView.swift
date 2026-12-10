import CordonCore
import SwiftUI

struct FilterListsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            ForEach(FilterListCategory.allCases) { category in
                Section {
                    ForEach(FilterListCatalog.lists(in: category)) { list in
                        Toggle(isOn: binding(for: list)) {
                            FilterListLabel(list: list, isFailing: model.report?.failedListIDs.contains(list.id) == true)
                        }
                    }
                } header: {
                    Text(category.title)
                } footer: {
                    Text(category.summary)
                }
            }
        }
        .readableWidth()
        .navigationTitle("Filter Lists")
    }

    private func binding(for list: FilterList) -> Binding<Bool> {
        Binding {
            model.isListEnabled(list)
        } set: { isEnabled in
            model.setList(list, isEnabled: isEnabled)
        }
    }
}

private struct FilterListLabel: View {
    let list: FilterList
    let isFailing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: list.name)
            Text(verbatim: list.url.host() ?? "")
                .font(.footnote)
                .foregroundStyle(Color(.secondaryText))
            if isFailing {
                Label("Last download failed", systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(Color(.secondaryText))
            }
        }
    }
}
