import SwiftUI

/// Shared spacing and sizing for Cordon's screens. Colors stay in the asset catalog
/// (AccentColor, SecondaryText).
enum DesignTokens {
    enum Spacing {
        static let xSmall: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let xLarge: CGFloat = 24
    }

    /// Minimum hit target from the HIG.
    static let minimumHitTarget: CGFloat = 44

    /// Safari's rule limit for one content blocker.
    static let blockerRuleCapacity = 150_000
}

/// The one full-width primary action style: Liquid Glass prominent on iOS/macOS 26 and later,
/// bordered prominent before that, always a large capsule tinted with the accent.
private struct PrimaryActionButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        styled(content)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Color(.accent))
    }

    @ViewBuilder
    private func styled(_ content: Content) -> some View {
        if #available(iOS 26, macOS 26, *) {
            content.buttonStyle(.glassProminent)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}

/// Text-only label for primaryActionButton(): semibold headline, centered, filling the width.
/// One line at normal sizes, wrapping at accessibility sizes.
struct PrimaryActionLabel: View {
    let title: LocalizedStringResource
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(_ title: LocalizedStringResource) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.headline)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.85)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: DesignTokens.Spacing.xLarge)
    }
}

extension View {
    func primaryActionButton() -> some View {
        modifier(PrimaryActionButtonModifier())
    }
}
