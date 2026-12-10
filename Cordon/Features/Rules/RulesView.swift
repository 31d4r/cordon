import SwiftUI

/// Editor for the user's own rules, in Adblock Plus syntax.
struct RulesView: View {
    @Environment(AppModel.self) private var model
    @State private var draft = ""
    @State private var hasLoadedDraft = false

    var body: some View {
        List {
            Section {
                TextEditor(text: $draft)
                    .font(.body.monospaced())
                    .frame(minHeight: 220)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .accessibilityLabel("Custom rules")
            } header: {
                Text("One Rule per Line")
            } footer: {
                if let report = model.report?.customRules, !model.settings.customRules.isEmpty {
                    Text("Active: \(report.acceptedCount). Not supported in Safari: \(report.unsupportedCount).")
                }
            }

            Section("Examples") {
                example("||ads.example.com^", "Blocks a domain and its subdomains.")
                example("example.com##.banner", "Hides elements matching a CSS selector on one site.")
                example("@@||example.com^$document", "Turns off all blocking on a site.")
            }
        }
        .readableWidth()
        .navigationTitle("Rules")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    Task { await model.saveCustomRules(draft) }
                }
                .disabled(draft == model.settings.customRules || model.isUpdating)
            }
        }
        .onAppear {
            guard !hasLoadedDraft else { return }
            draft = model.settings.customRules
            hasLoadedDraft = true
        }
    }

    private func example(_ rule: String, _ explanation: LocalizedStringResource) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: rule)
                .font(.callout.monospaced())
                .textSelection(.enabled)
            Text(explanation)
                .font(.footnote)
                .foregroundStyle(Color(.secondaryText))
        }
    }
}
