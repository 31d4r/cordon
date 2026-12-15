import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(LanguageSettings.self) private var language
    @Environment(\.locale) private var locale
    @State private var isConfirmingReset = false

    var body: some View {
        List {
            Section {
                Toggle("Automatic Updates", isOn: automaticUpdatesBinding)
            } footer: {
                Text("Checks for filter updates about once a day.")
            }

            Section {
                NavigationLink(value: SettingsRoute.language) {
                    LabeledContent {
                        Text(verbatim: Locale.endonym(for: language.effectiveCode))
                            .foregroundStyle(Color(.secondaryText))
                    } label: {
                        Text("Language")
                    }
                }
            }

            Section {
                NavigationLink("About Cordon", value: SettingsRoute.about)
                NavigationLink("Acknowledgements", value: SettingsRoute.credits)
            }

            Section {
                Button("Reset to Defaults", role: .destructive) {
                    isConfirmingReset = true
                }
            } footer: {
                Text(verbatim: "Cordon \(AppVersion.marketing)")
                    .font(.footnote)
                    .foregroundStyle(Color(.secondaryText))
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .padding(.top, DesignTokens.Spacing.large)
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("Settings"))
        .confirmationDialog("Reset Cordon to its defaults?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) {
                Task { await model.resetToDefaults() }
            }
        } message: {
            Text("The default filter lists are turned back on, and your custom rules and allowed websites are deleted.")
        }
    }

    private var automaticUpdatesBinding: Binding<Bool> {
        Binding {
            model.settings.isAutomaticUpdateEnabled
        } set: { isEnabled in
            model.setAutomaticUpdates(isEnabled)
        }
    }
}

/// The marketing version (CFBundleShortVersionString) only, never the build number.
enum AppVersion {
    static var marketing: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }
}
