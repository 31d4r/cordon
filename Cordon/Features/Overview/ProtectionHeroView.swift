import CordonCore
import SwiftUI

/// What Overview tells the user about protection, derived from the real Safari states.
enum ProtectionSummary: Hashable {
    case checking
    case paused
    case protected
    case partial(on: Int, total: Int)
    case off
    /// Safari couldn't report the state of every blocker, and none is known to be on.
    case unknown

    init(states: [BlockerBucket: BlockerState], isPaused: Bool) {
        let all = BlockerBucket.allCases
        if states.isEmpty {
            self = .checking
            return
        }
        if isPaused {
            self = .paused
            return
        }
        let on = all.filter { states[$0] == .enabled }.count
        let unknown = all.filter { (states[$0] ?? .unknown) == .unknown }.count
        if on == all.count {
            self = .protected
        } else if on > 0 {
            self = .partial(on: on, total: all.count)
        } else if unknown > 0 {
            self = .unknown
        } else {
            self = .off
        }
    }
}

/// The status at the top of Overview: a shield, one short headline, one secondary line and,
/// only when something needs doing, one text-only button. No card, tint or border.
struct ProtectionHeroView: View {
    let summary: ProtectionSummary
    let showSetup: () -> Void
    let resume: () -> Void
    var compact = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var shieldSize = 60

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.large) {
            VStack(spacing: DesignTokens.Spacing.medium) {
                Image(systemName: symbol)
                    .font(.system(size: compact ? shieldSize * 0.6 : shieldSize))
                    .foregroundStyle(summary == .protected ? Color(.accent) : Color(.secondaryText))
                    .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace))
                    .accessibilityHidden(true)

                VStack(spacing: DesignTokens.Spacing.xSmall) {
                    Text(headline)
                        .font(compact ? .title2.bold() : .largeTitle.bold())
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Color(.secondaryText))
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            }

            if compact {
                primaryAction
                    .buttonStyle(.borderless)
                    .padding(.vertical, DesignTokens.Spacing.xSmall)
                    .background(Color(.accent).opacity(0.14), in: Capsule())
            } else {
                primaryAction.primaryActionButton()
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? DesignTokens.Spacing.xSmall : DesignTokens.Spacing.xLarge)
        .animation(reduceMotion ? nil : .snappy(duration: 0.35), value: summary)
    }

    @ViewBuilder
    private var primaryAction: some View {
        switch summary {
        case .partial, .off, .unknown:
            Button(action: showSetup) {
                PrimaryActionLabel("Turn On in Safari")
            }
            .accessibilityHint("Shows how to turn on the Cordon blockers in Safari.")
        case .paused:
            Button(action: resume) {
                PrimaryActionLabel("Resume")
            }
        case .checking, .protected:
            EmptyView()
        }
    }

    private var symbol: String {
        switch summary {
        case .protected: "shield.fill"
        case .off: "shield.slash"
        case .checking, .paused, .partial, .unknown: "shield"
        }
    }

    private var headline: LocalizedStringResource {
        switch summary {
        case .checking: "Checking"
        case .paused: "Paused"
        case .protected: "Protected"
        case .partial: "Partly On"
        case .off: "Off"
        case .unknown: "Unknown"
        }
    }

    private var subtitle: LocalizedStringResource {
        switch summary {
        case .checking: "Reading Safari settings"
        case .paused: "Safari loads pages without Cordon's rules"
        case .protected: "All 5 blockers on in Safari"
        case let .partial(on, total): "\(on) of \(total) blockers on"
        case .off: "Turn on Cordon in Safari settings"
        case .unknown:
            #if targetEnvironment(simulator)
            "Status unavailable in Simulator"
            #else
            "Check Cordon in Safari settings"
            #endif
        }
    }
}
