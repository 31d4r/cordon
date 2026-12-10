import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var isConfirmingReset = false

    var body: some View {
        List {
            Section {
                Toggle("Update Filters Automatically", isOn: automaticUpdatesBinding)
            } footer: {
                Text("Cordon downloads filter list updates about once a day.")
            }

            Section {
                NavigationLink("About Cordon", value: SettingsRoute.about)
                NavigationLink("Filter List Credits", value: SettingsRoute.credits)
            }

            Section {
                Button("Reset to Defaults", role: .destructive) {
                    isConfirmingReset = true
                }
            } footer: {
                Text("Turns the default filter lists back on and removes your custom rules and allowed websites.")
            }
        }
        .readableWidth()
        .navigationTitle("Settings")
        .confirmationDialog("Reset Cordon to its defaults?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) {
                Task { await model.resetToDefaults() }
            }
        } message: {
            Text("Your custom rules and allowed websites will be deleted.")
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
