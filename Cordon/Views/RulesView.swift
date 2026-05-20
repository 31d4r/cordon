import SwiftUI

/// Custom EasyList-style rules editor.
struct RulesView: View {
    @Environment(AppState.self) private var appState
    @State private var rulesText = ""
    @State private var hasChanges = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Add EasyList-style rules, one per line.")
                        .font(.callout)
                        .foregroundStyle(.secondary)

                    Text("\(ruleCount) rules")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                Button("Save") {
                    Task { await saveRules() }
                }
                .disabled(!hasChanges)
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 8)

            TextEditor(text: $rulesText)
                .font(.body.monospaced())
                .scrollContentBackground(.hidden)
                .padding(12)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(.quaternary, lineWidth: 1)
                }
                .padding(.horizontal)
                .onChange(of: rulesText) { _, _ in
                    hasChanges = true
                }

            if rulesText.isEmpty {
                Text("Example: ||tracker.example.com^")
                    .font(.caption.monospaced())
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear {
            rulesText = appState.configuration.filter.rules.joined(separator: "\n")
            hasChanges = false
        }
    }

    private var ruleCount: Int {
        rulesText
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .count
    }

    private func saveRules() async {
        await appState.saveRules(rulesText)
        hasChanges = false
    }
}
