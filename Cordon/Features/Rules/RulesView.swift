import CordonCore
import SwiftUI

/// The user's own rules, shown as a list. The stored text stays the source of truth.
struct RulesView: View {
    @Environment(\.locale) private var locale
    @Environment(AppModel.self) private var model
    @State private var showsAddRule = false
    @State private var showsTextEditor = false

    private var rules: CustomRuleLines { CustomRuleLines(text: model.settings.customRules) }

    var body: some View {
        Group {
            if rules.entries.isEmpty {
                emptyState
            } else {
                rulesList
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("Rules"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showsAddRule = true
                } label: {
                    Label("Add Rule", systemImage: "plus")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        showsTextEditor = true
                    } label: {
                        Label("Edit as Text", systemImage: "text.alignleft")
                    }
                } label: {
                    Label("More", systemImage: "ellipsis")
                }
            }
        }
        .sheet(isPresented: $showsAddRule) {
            AddRuleSheet { rule in
                var updated = rules
                updated.append(rule)
                save(updated.text)
            }
        }
        .sheet(isPresented: $showsTextEditor) {
            RulesTextEditorSheet(text: model.settings.customRules) { newText in
                save(newText)
            }
        }
    }

    private var rulesList: some View {
        List {
            Section {
                ForEach(rules.entries) { entry in
                    RuleRow(entry: entry)
                }
                .onDelete { offsets in
                    var updated = rules
                    updated.remove(lineIndexes: offsets.map { updated.entries[$0].id })
                    save(updated.text)
                }
            } footer: {
                if rules.ruleCount > 0 {
                    Text("\(rules.ruleCount) rules")
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Custom Rules", systemImage: "text.badge.plus")
        } description: {
            Text("Add your own rules to block, hide or allow things the filter lists don't cover.")
        } actions: {
            Button("Add Rule") { showsAddRule = true }
                .buttonStyle(.borderedProminent)
        }
    }

    private func save(_ text: String) {
        guard text != model.settings.customRules else { return }
        Task { await model.saveCustomRules(text) }
    }
}

/// One rule: the rule in monospaced text, with a quiet caption when Safari can't use it.
private struct RuleRow: View {
    let entry: CustomRuleLines.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
            Text(verbatim: entry.text)
                .font(.body.monospaced())
                .environment(\.layoutDirection, .leftToRight)
                .foregroundStyle(entry.kind == .comment ? Color(.secondaryText) : Color.primary)
                .textSelection(.enabled)
            if entry.kind == .unsupported {
                Text("Not supported in Safari")
                    .font(.footnote)
                    .foregroundStyle(Color(.secondaryText))
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Adds one rule: a monospaced field, a quiet line saying what the rule does or why it
/// can't be added, and tappable examples.
private struct AddRuleSheet: View {
    @Environment(\.locale) private var locale
    let onAdd: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @FocusState private var isFocused: Bool

    private var check: CustomRuleCheck { CustomRuleCheck(input) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Rule", text: $input, prompt: Text(verbatim: "||ads.example.com^"))
                        .font(.body.monospaced())
                        .environment(\.layoutDirection, .leftToRight)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                        .focused($isFocused)
                        .onSubmit(add)
                        .submitLabel(.done)
                } footer: {
                    feedback
                }

                Section("Examples") {
                    example("||ads.example.com^", "Blocks a domain and its subdomains.")
                    example("example.com##.banner", "Hides elements matching a CSS selector on one site.")
                    example("@@||example.com^$document", "Turns off all blocking on a site.")
                }
            }
            .navigationTitle(locale.localized("Add Rule"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: add)
                        .disabled(!check.canAdd)
                }
            }
            .onAppear { isFocused = true }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private var feedback: some View {
        switch check {
        case .empty:
            Text("One rule, in Adblock Plus syntax.")
        case .multipleLines:
            Text("Add one rule at a time, or use Edit as Text for several.")
        case .comment:
            Text("This is a comment, not a rule.")
        case .unsupported:
            Text("Safari can't use this kind of rule.")
        case .validBadfilter:
            Text("Removes a matching rule.")
        case .valid(let rule):
            Text(CustomRuleDescription.text(for: rule, locale: locale))
        }
    }

    private func example(_ rule: String, _ explanation: LocalizedStringResource) -> some View {
        Button {
            input = rule
        } label: {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                Text(verbatim: rule)
                    .font(.callout.monospaced())
                    .environment(\.layoutDirection, .leftToRight)
                    .foregroundStyle(Color.primary)
                Text(explanation)
                    .font(.footnote)
                    .foregroundStyle(Color(.secondaryText))
            }
        }
        .accessibilityHint("Fills in the rule field.")
    }

    private func add() {
        guard check.canAdd else { return }
        onAdd(input.trimmingCharacters(in: .whitespacesAndNewlines))
        dismiss()
    }
}

/// The full rules text for bulk editing and pasting. Done saves, Cancel discards.
private struct RulesTextEditorSheet: View {
    @Environment(\.locale) private var locale
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var draft: String

    init(text: String, onSave: @escaping (String) -> Void) {
        self.onSave = onSave
        _draft = State(initialValue: text)
    }

    var body: some View {
        NavigationStack {
            TextEditor(text: $draft)
                .font(.body.monospaced())
                .environment(\.layoutDirection, .leftToRight)
                .autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .padding(.horizontal, DesignTokens.Spacing.small)
                .accessibilityLabel("Custom rules, one rule per line")
                .navigationTitle(locale.localized("Edit as Text"))
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            onSave(draft)
                            dismiss()
                        }
                    }
                }
        }
    }
}
