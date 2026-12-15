import CordonCore
import SwiftUI

/// Websites where Cordon blocks nothing, shown as a plain list like the Rules tab.
struct AllowlistView: View {
    @Environment(\.locale) private var locale
    @Environment(AppModel.self) private var model
    @State private var showsAddWebsite = false
    @State private var confirmsRemoveAll = false

    private var domains: [String] { model.settings.allowlist.sorted() }

    var body: some View {
        Group {
            if domains.isEmpty {
                emptyState
            } else {
                domainList
            }
        }
        .readableWidth()
        .navigationTitle(locale.localized("Allowlist"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showsAddWebsite = true
                } label: {
                    Label("Add Website", systemImage: "plus")
                }
            }
            if !domains.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button(role: .destructive) {
                            confirmsRemoveAll = true
                        } label: {
                            Label("Remove All", systemImage: "trash")
                        }
                    } label: {
                        Label("More", systemImage: "ellipsis")
                    }
                }
            }
        }
        .confirmationDialog("Remove all allowed websites?", isPresented: $confirmsRemoveAll, titleVisibility: .visible) {
            Button("Remove All", role: .destructive) {
                model.removeAllowlistDomains(model.settings.allowlist)
            }
        }
        .sheet(isPresented: $showsAddWebsite) {
            AddWebsiteSheet()
        }
    }

    private var domainList: some View {
        List {
            Section {
                ForEach(domains, id: \.self) { domain in
                    Text(verbatim: domain)
                        .environment(\.layoutDirection, .leftToRight)
                }
                .onDelete { offsets in
                    model.removeAllowlistDomains(offsets.map { domains[$0] })
                }
            } footer: {
                Text("\(domains.count) websites")
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Allowed Websites", systemImage: "checkmark.shield")
        } description: {
            Text("Cordon won't block anything on websites you add here.")
        } actions: {
            Button("Add Website") { showsAddWebsite = true }
                .buttonStyle(.borderedProminent)
        }
    }
}

/// Adds one allowed website: a URL field and a quiet line with the normalized domain,
/// or why it can't be added.
private struct AddWebsiteSheet: View {
    @Environment(\.locale) private var locale
    private enum Check: Equatable {
        case empty
        case invalid
        case duplicate(String)
        case valid(String)
    }

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @FocusState private var isFocused: Bool

    private var check: Check {
        guard !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .empty }
        guard let domain = DomainName.normalized(input) else { return .invalid }
        return model.settings.allowlist.contains(domain) ? .duplicate(domain) : .valid(domain)
    }

    private var canAdd: Bool {
        if case .valid = check { return true }
        return false
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Website", text: $input, prompt: Text(verbatim: "example.com"))
                        .environment(\.layoutDirection, .leftToRight)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        #endif
                        .focused($isFocused)
                        .submitLabel(.done)
                        .onSubmit(add)
                        .accessibilityLabel("Website to allow")
                } footer: {
                    feedback
                }
            }
            .navigationTitle(locale.localized("Add Website"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: add)
                        .disabled(!canAdd)
                }
            }
            .onAppear { isFocused = true }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private var feedback: some View {
        switch check {
        case .empty:
            Text("Enter a domain or paste a link.")
        case .invalid:
            Text("That isn't a website address.")
        case .duplicate(let domain):
            Text("\(domain) is already allowed.")
        case .valid(let domain):
            Text("Also covers subdomains of \(domain).")
        }
    }

    private func add() {
        guard case .valid = check else { return }
        if model.addAllowlistDomain(input) {
            dismiss()
        }
    }
}
