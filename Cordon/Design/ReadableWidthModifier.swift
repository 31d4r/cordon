import SwiftUI

/// Keeps content in a column of about 700 pt on wide windows by adding horizontal
/// safe-area padding, which also works next to the iPad sidebar.
struct ReadableWidthModifier: ViewModifier {
    var maximumWidth: CGFloat = 700
    @State private var containerWidth: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .safeAreaPadding(.horizontal, max(0, (containerWidth - maximumWidth) / 2))
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                containerWidth = width
            }
    }
}

extension View {
    func readableWidth() -> some View {
        modifier(ReadableWidthModifier())
    }
}
