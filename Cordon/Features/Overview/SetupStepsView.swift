import CordonCore
import SwiftUI

/// How to turn the blockers on: a button that opens Safari's extension settings where the
/// system allows it, followed by written steps that always stay visible as the fallback.
struct SetupStepsView: View {
    @Environment(AppModel.self) private var model
    @State private var couldNotOpenSettings = false

    var body: some View {
        if model.canOpenSafariExtensionSettings {
            Button {
                Task {
                    couldNotOpenSettings = await !model.openSafariExtensionSettings()
                }
            } label: {
                Label("Open Safari Extensions Settings", systemImage: "safari")
            }
            .accessibilityHint("Opens Safari's settings, where you turn on the Cordon blockers.")

            if couldNotOpenSettings {
                Label {
                    Text("Cordon couldn't open Safari's settings. Follow the steps below instead.")
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
                .font(.footnote)
                .foregroundStyle(Color(.secondaryText))
            }
        }

        #if os(iOS)
        SetupStepRow(number: 1, text: "Open the Settings app.")
        SetupStepRow(number: 2, text: "Tap Apps, then tap Safari.")
        SetupStepRow(number: 3, text: "Tap Extensions.")
        SetupStepRow(number: 4, text: "Tap a Cordon blocker, then turn on Allow Extension.")
        SetupStepRow(number: 5, text: "Go back and repeat step 4 for each Cordon blocker.")
        #else
        SetupStepRow(number: 1, text: "Open Safari.")
        SetupStepRow(number: 2, text: "In the menu bar, choose Safari > Settings.")
        SetupStepRow(number: 3, text: "Click Extensions.")
        SetupStepRow(number: 4, text: "Select the checkbox next to each Cordon blocker.")
        #endif
    }
}

/// Names every blocker so people know what to look for in Safari's list.
struct SetupStepsFooter: View {
    @Environment(\.locale) private var locale

    var body: some View {
        Text("Cordon has five blockers: \(blockerNames). If you use Safari profiles, turn them on for each profile.")
    }

    private var blockerNames: String {
        BlockerBucket.allCases
            .map { String(localized: $0.title) }
            .formatted(.list(type: .and).locale(locale))
    }
}

/// One numbered step. The number is real text, so VoiceOver reads it with the step.
private struct SetupStepRow: View {
    let number: Int
    let text: LocalizedStringResource
    @ScaledMetric(relativeTo: .body) private var numberWidth = 24

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(number).")
                .monospacedDigit()
                .fontWeight(.semibold)
                .foregroundStyle(.tint)
                .frame(minWidth: numberWidth, alignment: .leading)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
