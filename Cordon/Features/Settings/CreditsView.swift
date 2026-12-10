import CordonCore
import SwiftUI

/// Names every filter list and links to its source. Each list is maintained by its
/// authors and used under its own license.
struct CreditsView: View {
    var body: some View {
        List {
            Section {
                ForEach(FilterListCatalog.all) { list in
                    Link(destination: list.url) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: list.name)
                            Text(verbatim: list.url.host() ?? "")
                                .font(.footnote)
                                .foregroundStyle(Color(.secondaryText))
                        }
                    }
                }
            } footer: {
                Text("Filter lists are maintained by their authors and used under their own licenses.")
            }
        }
        .readableWidth()
        .navigationTitle("Filter List Credits")
    }
}
