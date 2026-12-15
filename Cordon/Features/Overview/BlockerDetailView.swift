import CordonCore
import SwiftUI

/// Short name of one blocker inside the app, without the "Cordon" prefix Safari shows.
extension BlockerBucket {
    var shortTitle: LocalizedStringResource {
        switch self {
        case .ads: "Ads"
        case .privacy: "Privacy"
        case .annoyances: "Annoyances"
        case .security: "Security"
        case .custom: "Custom"
        }
    }
}

/// Details for one Safari blocker: its state, rule count, capacity, a limit warning if rules
/// were dropped, and the filter lists that feed it.
struct BlockerDetailView: View {
    let bucket: BlockerBucket
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale

    private var report: BucketReport? { model.report?.buckets[bucket] }
    private var state: BlockerState { model.blockerStates[bucket] ?? .unknown }

    private var listNames: [String] {
        (report?.listIDs ?? []).compactMap { FilterListCatalog.list(id: $0)?.name }
    }

    var body: some View {
        List {
            Section {
                LabeledContent { Text(stateText) } label: { Text("Status in Safari") }
                if let report {
                    LabeledContent("Rules") {
                        Text(report.ruleCount, format: .number.locale(locale))
                    }
                    if report.ruleCount > 0 {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.small) {
                            ProgressView(
                                value: Double(min(report.ruleCount, DesignTokens.blockerRuleCapacity)),
                                total: Double(DesignTokens.blockerRuleCapacity)
                            )
                            .tint(Color(.secondaryText))
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text("Capacity"))
                        .accessibilityValue(Text("\(report.ruleCount) of \(DesignTokens.blockerRuleCapacity) rules used"))
                    }
                }
            } footer: {
                if let report, report.droppedCount > 0 {
                    Text("\(report.droppedCount) rules were left out because this blocker reached Safari's limit. Turn off a list to make room.")
                }
            }

            Section("Filter Lists") {
                if listNames.isEmpty {
                    Text("No lists on")
                        .foregroundStyle(Color(.secondaryText))
                } else {
                    ForEach(listNames, id: \.self) { name in
                        Text(name)
                    }
                }
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized(bucket.shortTitle))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var stateText: LocalizedStringResource {
        switch state {
        case .enabled: "On"
        case .disabled: "Off"
        case .unknown: "Unknown"
        }
    }
}
