import CordonCore
import SwiftUI

/// Sheet with the steps to turn Cordon's blockers on in Safari. Opened from the Overview hero.
struct SetupSheet: View {
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                SetupStepsView()
            }
            .navigationTitle(locale.localized("Turn On Cordon in Safari"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// A text-only button that opens Safari's extension settings where the system allows it,
/// followed by plain numbered steps that always stay visible as the fallback.
struct SetupStepsView: View {
    @Environment(AppModel.self) private var model
    @State private var couldNotOpenSettings = false

    var body: some View {
        if model.canOpenSafariExtensionSettings {
            Section {
                Button {
                    Task {
                        couldNotOpenSettings = await !model.openSafariExtensionSettings()
                    }
                } label: {
                    PrimaryActionLabel("Open Safari Extensions Settings")
                }
                .primaryActionButton()
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .accessibilityHint("Opens Safari's settings, where you turn on the Cordon blockers.")
            } footer: {
                if couldNotOpenSettings {
                    Text("Cordon couldn't open Safari's settings. Follow the steps below instead.")
                }
            }
        }

        Section {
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
        } footer: {
            SetupStepsFooter()
        }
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
            .map { locale.localized($0.title) }
            .formatted(.list(type: .and).locale(locale))
    }
}

/// One numbered step. The number is plain secondary text, and VoiceOver reads it with the step.
private struct SetupStepRow: View {
    let number: Int
    let text: LocalizedStringResource
    @ScaledMetric(relativeTo: .body) private var numberWidth = 20

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.medium) {
            Text(number, format: .number)
                .monospacedDigit()
                .foregroundStyle(Color(.secondaryText))
                .frame(minWidth: numberWidth, alignment: .trailing)
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Step \(number), \(Text(text))"))
    }
}
