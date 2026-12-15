import CordonCore
import SwiftUI

/// Names every filter list and links to its source, grouped by category like Filter Lists.
/// Each list is maintained by its authors and used under its own license.
struct CreditsView: View {
    var body: some View {
        List {
            ForEach(FilterListCategory.allCases) { category in
                Section {
                    ForEach(FilterListCatalog.lists(in: category)) { list in
                        Link(destination: list.url) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: list.name)
                                    .foregroundStyle(Color.primary)
                                Text(verbatim: list.url.host() ?? "")
                                    .font(.footnote)
                                    .foregroundStyle(Color(.secondaryText))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                } header: {
                    Text(category == .regional ? "Languages" : category.title)
                } footer: {
                    if category == FilterListCategory.allCases.last {
                        Text("Filter lists are maintained by their authors and used under their own licenses.")
                    }
                }
            }
        }
        .readableWidth()
        .navigationTitle("Acknowledgements")
    }
}
