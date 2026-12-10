import SwiftUI

/// Where to turn the blockers on. Apps can't do this for the user.
struct SetupStepsView: View {
    #if os(macOS)
    @Environment(AppModel.self) private var model
    #endif

    var body: some View {
        #if os(iOS)
        step(1, "Open the Settings app.")
        step(2, "Tap Apps, then Safari.")
        step(3, "Tap Extensions.")
        step(4, "Turn on every Cordon blocker.")
        #else
        step(1, "Open Safari.")
        step(2, "Choose Safari > Settings, then click Extensions.")
        step(3, "Select the checkbox next to every Cordon blocker.")
        Button("Open Safari Extensions Settings") {
            Task { await model.openSafariExtensionSettings() }
        }
        #endif
    }

    private func step(_ number: Int, _ text: LocalizedStringResource) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: "\(number).circle")
                .foregroundStyle(.tint)
        }
    }
}
