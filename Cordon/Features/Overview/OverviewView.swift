import CordonCore
import SwiftUI

struct OverviewView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        List {
            Section {
                ProtectionStatusView()
                if model.showsPauseToggle {
                    Toggle(isOn: pausedBinding) {
                        Label("Pause Blocking", systemImage: "pause.circle")
                    }
                    .transition(.opacity)
                }
            } footer: {
                if model.showsPauseToggle {
                    Text("While paused, Safari loads every page without Cordon's rules.")
                }
            }

            if model.hasBlockersNeedingSetup {
                Section {
                    SetupStepsView()
                } header: {
                    Text("Turn On Cordon in Safari")
                } footer: {
                    SetupStepsFooter()
                }
            }

            Section {
                ForEach(BlockerBucket.allCases) { bucket in
                    BlockerStatusRow(
                        bucket: bucket,
                        state: model.blockerStates[bucket] ?? .unknown,
                        ruleCount: model.report?.buckets[bucket]?.ruleCount
                    )
                }
            } header: {
                Text("Safari Blockers")
            } footer: {
                Text("Each blocker holds up to 150,000 rules, so Cordon spreads its rules across five.")
            }

            Section("Filter Updates") {
                updateStatus
                Button {
                    Task { await model.updateFilters() }
                } label: {
                    Label("Update Filters Now", systemImage: "arrow.clockwise")
                }
                .disabled(model.isUpdating)
                if let problem = model.problem {
                    Label {
                        Text(problem)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                    }
                }
                if !model.hasSharedContainer {
                    Label {
                        Text("This build has no App Group, so Safari can't read Cordon's rules.")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                    }
                }
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: model.showsPauseToggle)
        .readableWidth()
        .navigationTitle("Overview")
        .refreshable {
            await model.updateFilters()
        }
    }

    @ViewBuilder
    private var updateStatus: some View {
        if model.isUpdating {
            HStack(spacing: 12) {
                ProgressView()
                Text("Updating filter lists…")
            }
        } else if let report = model.report {
            LabeledContent("Last Updated", value: DisplayFormat(locale: locale).relative(report.date))
            LabeledContent("Rules in Safari") {
                Text(report.totalRuleCount, format: .number.locale(locale))
            }
        } else {
            Text("Filter lists haven't been downloaded yet.")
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

/// One-line summary at the top of Overview. Uses a symbol and text, never color alone.
private struct ProtectionStatusView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let total = BlockerBucket.allCases.count
        let enabled = model.enabledBlockerCount
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(title(enabled: enabled, total: total))
                    .font(.headline)
                if !model.isPaused, enabled > 0, enabled < total {
                    Text("\(enabled) of \(total) blockers are on in Safari")
                        .font(.subheadline)
                        .foregroundStyle(Color(.secondaryText))
                }
            }
        } icon: {
            Image(systemName: symbol(enabled: enabled, total: total))
                .foregroundStyle(.tint)
                .imageScale(.large)
        }
        .accessibilityElement(children: .combine)
    }

    private func title(enabled: Int, total: Int) -> LocalizedStringResource {
        if model.isPaused { return "Blocking is paused" }
        if enabled == total { return "Protection is on" }
        if enabled == 0 { return "Protection is off" }
        return "Protection is partly on"
    }

    private func symbol(enabled: Int, total: Int) -> String {
        if model.isPaused { return "pause.circle.fill" }
        if enabled == total { return "checkmark.shield.fill" }
        if enabled == 0 { return "shield.slash" }
        return "shield.lefthalf.filled"
    }
}
