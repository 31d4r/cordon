import SwiftUI

/// About Cordon: the privacy summary as three short plain rows.
struct AboutView: View {
    @Environment(\.locale) private var locale
    var body: some View {
        List {
            Section("Privacy") {
                Text("No account. No analytics. No tracking.")
                Text("Safari applies rules on your device. Cordon never sees the sites you visit.")
                Text("Cordon only downloads the filter lists you turn on, directly from their publishers.")
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("About Cordon"))
    }
}
