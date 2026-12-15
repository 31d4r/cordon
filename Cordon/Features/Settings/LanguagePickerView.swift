import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Picks the app language: "System Default" first, then every language by its own name.
struct LanguagePickerView: View {
    @Environment(LanguageSettings.self) private var language
    @Environment(\.locale) private var locale

    var body: some View {
        List {
            Section {
                row(title: locale.localized("System Default"), subtitle: nil, isSelected: language.chosenCode == nil) {
                    language.choose(nil)
                }
                ForEach(LanguageSettings.supportedCodes, id: \.self) { code in
                    let endonym = Locale.endonym(for: code)
                    let localizedName = locale.name(ofLanguage: code)
                    row(
                        title: endonym,
                        subtitle: localizedName == endonym ? nil : localizedName,
                        isSelected: language.chosenCode == code,
                        languageCode: code
                    ) {
                        language.choose(code)
                    }
                }
            } footer: {
                #if os(iOS)
                Button {
                    openSystemSettings()
                } label: {
                    Text("You can also change this in the Settings app.")
                        .font(.footnote)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color(.secondaryText))
                #endif
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("Language"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func row(
        title: String,
        subtitle: String?,
        isSelected: Bool,
        languageCode: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall / 2) {
                    Text(verbatim: title)
                        .foregroundStyle(Color.primary)
                    if let subtitle {
                        Text(verbatim: subtitle)
                            .font(.footnote)
                            .foregroundStyle(Color(.secondaryText))
                    }
                }
                .environment(\.layoutDirection, languageCode.map(direction(of:)) ?? localeDirection)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color(.accent))
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var localeDirection: LayoutDirection {
        direction(of: locale.identifier)
    }

    /// Shows each language's names in their own direction, so Arabic reads right to left.
    private func direction(of code: String) -> LayoutDirection {
        Locale.Language(identifier: code).characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }

    #if os(iOS)
    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
    #endif
}
