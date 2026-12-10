import CordonCore
import SwiftUI

struct BlockerStatusRow: View {
    let bucket: BlockerBucket
    let state: BlockerState
    let ruleCount: Int?
    @ScaledMetric(relativeTo: .body) private var iconWidth = 28

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: bucket.systemImage)
                .foregroundStyle(.tint)
                .frame(width: iconWidth)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(bucket.title)
                if let ruleCount {
                    Text("\(ruleCount) rules")
                        .font(.footnote)
                        .foregroundStyle(Color(.secondaryText))
                }
            }
            Spacer(minLength: 8)
            stateLabel
                .font(.subheadline)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var stateLabel: some View {
        switch state {
        case .enabled:
            Label {
                Text("On")
            } icon: {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint)
            }
        case .disabled:
            Label("Off", systemImage: "xmark.circle")
                .foregroundStyle(Color(.secondaryText))
        case .unknown:
            Label("Unknown", systemImage: "questionmark.circle")
                .foregroundStyle(Color(.secondaryText))
        }
    }
}
