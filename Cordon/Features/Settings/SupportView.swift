import StoreKit
import SwiftUI

/// Optional tip jar. Plain list rows with the App Store's localized prices; nothing here unlocks features.
struct SupportView: View {
    @Environment(SupportStore.self) private var store
    @Environment(\.locale) private var locale

    var body: some View {
        List {
            Section {
                Text("Cordon is free and open source, and everything stays free. If you'd like to support its development, you can leave a tip.")
            }

            Section {
                if store.products.isEmpty {
                    switch store.loadState {
                    case .unavailable:
                        unavailableRow
                    default:
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                    }
                } else {
                    ForEach(store.tips, id: \.id) { product in
                        productRow(product, title: tipTitle(for: product.id))
                    }
                }
            } header: {
                if !store.tips.isEmpty {
                    Text("Tips")
                }
            } footer: {
                Text("Tips unlock no features. Every feature stays free for everyone.")
            }

            if let supporter = store.supporter {
                Section {
                    productRow(supporter, title: locale.localized("Supporter"))
                } footer: {
                    Text("Supporter is a one-time purchase. Its only effect is a small thank-you line in Settings.")
                }
            }

            Section {
                Button {
                    Task { await store.restore() }
                } label: {
                    HStack {
                        Text("Restore Purchases")
                        if store.isRestoring {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(store.isRestoring || store.purchasingID != nil)
            } footer: {
                if let notice = store.notice {
                    Text(verbatim: noticeText(notice))
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("Support Cordon"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            if store.loadState != .loaded {
                await store.loadProducts()
            }
            await store.refreshEntitlements()
        }
        .onDisappear {
            store.notice = nil
        }
    }

    private var unavailableRow: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
            Text("Purchases aren't available right now.")
                .foregroundStyle(Color(.secondaryText))
            Button("Try Again") {
                Task { await store.loadProducts() }
            }
            .buttonStyle(.borderless)
        }
    }

    private func productRow(_ product: Product, title: String) -> some View {
        let isOwned = product.id == SupportProductID.supporter && store.isSupporter
        return HStack {
            Text(verbatim: title)
            Spacer(minLength: DesignTokens.Spacing.medium)
            if isOwned {
                Text("Purchased")
                    .foregroundStyle(Color(.secondaryText))
            } else if store.purchasingID == product.id {
                ProgressView()
                    .frame(minWidth: DesignTokens.minimumHitTarget, minHeight: DesignTokens.minimumHitTarget)
            } else {
                Button {
                    Task { await store.purchase(product) }
                } label: {
                    Text(verbatim: product.displayPrice)
                        .monospacedDigit()
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .disabled(store.purchasingID != nil || store.isRestoring)
                .accessibilityLabel(Text(verbatim: title))
                .accessibilityValue(Text(verbatim: product.displayPrice))
                .accessibilityHint(Text("Buy"))
            }
        }
    }

    private func tipTitle(for id: String) -> String {
        switch id {
        case SupportProductID.tipSmall: locale.localized("Small Tip")
        case SupportProductID.tipMedium: locale.localized("Medium Tip")
        case SupportProductID.tipLarge: locale.localized("Large Tip")
        default: store.products[id]?.displayName ?? id
        }
    }

    private func noticeText(_ notice: SupportStore.Notice) -> String {
        switch notice {
        case .thanked: locale.localized("Thank you for supporting Cordon.")
        case .pending: locale.localized("Your purchase is waiting for approval. It completes once it's approved.")
        case .failed: locale.localized("The purchase couldn't be completed. You haven't been charged.")
        case .restored: locale.localized("Your purchases have been restored.")
        case .nothingToRestore: locale.localized("No previous purchases were found.")
        case .restoreFailed: locale.localized("Purchases couldn't be restored.")
        }
    }
}
