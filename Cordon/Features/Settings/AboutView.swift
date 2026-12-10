import SwiftUI

struct AboutView: View {
    var body: some View {
        List {
            Section {
                LabeledContent("Version", value: Self.version)
            }
            Section("Privacy") {
                Text("Cordon has no account, no analytics and no tracking.")
                Text("Safari applies Cordon's rules on your device. Cordon never sees the websites you visit.")
                Text("The only network requests Cordon makes are downloads of the filter lists you turn on, straight from their publishers.")
            }
        }
        .readableWidth()
        .navigationTitle("About Cordon")
    }

    private static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }
}
