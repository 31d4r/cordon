import CordonCore
import SwiftUI

struct OverviewView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @State private var showsSetup = false
    /// Counts finished updates that had no problem, to trigger success feedback.
    @State private var successfulUpdates = 0

    private var summary: ProtectionSummary {
        ProtectionSummary(states: model.blockerStates, isPaused: model.isPaused)
    }

    private var droppedAnywhere: Bool {
        BlockerBucket.allCases.contains { (model.report?.buckets[$0]?.droppedCount ?? 0) > 0 }
    }

    var body: some View {
        List {
            Section {
                ProtectionHeroView(
                    summary: summary,
                    showSetup: { showsSetup = true },
                    resume: { Task { await model.setPaused(false) } }
                )
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            Section {
                ForEach(BlockerBucket.allCases) { bucket in
                    NavigationLink {
                        BlockerDetailView(bucket: bucket)
                    } label: {
                        LabeledContent {
                            Text(stateText(model.blockerStates[bucket] ?? .unknown))
                                .foregroundStyle(Color(.secondaryText))
                        } label: {
                            Text(bucket.shortTitle)
                        }
                    }
                    .accessibilityValue(stateName(model.blockerStates[bucket] ?? .unknown))
                }
            } header: {
                Text("Safari Blockers")
            } footer: {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                    if droppedAnywhere {
                        Text("Some lists exceed Safari's limit.")
                    }
                    if !model.showsPauseToggle {
                        updateFootnote
                    }
                }
            }

            if model.showsPauseToggle {
                Section {
                    Toggle("Pause Blocking", isOn: pausedBinding)
                } footer: {
                    updateFootnote
                }
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("Overview"))
        .refreshable {
            await model.updateFilters()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                updateToolbarButton
            }
        }
        .sensoryFeedback(.success, trigger: successfulUpdates)
        .sheet(isPresented: $showsSetup) {
            SetupSheet()
        }
        .onChange(of: model.isUpdating) { wasUpdating, isUpdating in
            if wasUpdating, !isUpdating, model.problem == nil {
                successfulUpdates += 1
            }
        }
    }

    /// The only updating indicator besides the toolbar spinner is none: while updating the
    /// toolbar shows a ProgressView, and this line keeps showing the last update.
    @ViewBuilder
    private var updateFootnote: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
            if let report = model.report {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    Text("Updated \(DisplayFormat(locale: locale).relative(report.date, to: context.date)) · \(ruleCountText(report.totalRuleCount))")
                }
            } else {
                Text("Filter lists haven't been downloaded yet.")
            }
            if let problem = model.problem {
                Text(problem)
            }
            if !model.hasSharedContainer {
                Text("This build has no App Group, so Safari can't read Cordon's rules.")
            }
        }
        .font(.footnote)
        .foregroundStyle(Color(.secondaryText))
    }

    /// The rule count with its plural form, formatted for the app language.
    private func ruleCountText(_ count: Int) -> String {
        var resource = LocalizedStringResource("\(count) rules")
        resource.locale = locale
        return String(localized: resource)
    }

    @ViewBuilder
    private var updateToolbarButton: some View {
        if model.isUpdating {
            ProgressView()
                .accessibilityLabel("Updating filter lists…")
        } else {
            Button {
                Task { await model.updateFilters() }
            } label: {
                Label("Update Filters", systemImage: "arrow.clockwise")
            }
        }
    }

    private func stateText(_ state: BlockerState) -> String {
        switch state {
        case .enabled: locale.localized("On")
        case .disabled: locale.localized("Off")
        case .unknown: "—"
        }
    }

    private func stateName(_ state: BlockerState) -> LocalizedStringResource {
        switch state {
        case .enabled: "On"
        case .disabled: "Off"
        case .unknown: "Unknown"
        }
    }

    private var pausedBinding: Binding<Bool> {
        Binding {
            model.isPaused
        } set: { isPaused in
            Task { await model.setPaused(isPaused) }
        }
    }
}
