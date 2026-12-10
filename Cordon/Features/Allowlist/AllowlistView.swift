import SwiftUI

/// Websites where Cordon blocks nothing.
struct AllowlistView: View {
    @Environment(AppModel.self) private var model
    @State private var newDomain = ""
    @State private var isShowingInvalidDomain = false

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("example.com", text: $newDomain)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        #endif
                        .onSubmit(add)
                        .accessibilityLabel("Website to allow")
                    Button("Add", action: add)
                        .disabled(newDomain.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } footer: {
                Text("Cordon doesn't block anything on these websites or their subdomains.")
            }

            Section("Allowed Websites") {
                if model.settings.allowlist.isEmpty {
                    ContentUnavailableView {
                        Label("No Allowed Websites", systemImage: "checkmark.shield")
                    } description: {
                        Text("Add a website above if Cordon breaks it.")
                    }
                } else {
                    ForEach(model.settings.allowlist, id: \.self) { domain in
                        Text(verbatim: domain)
                            .contextMenu {
                                Button("Remove", systemImage: "trash", role: .destructive) {
                                    model.removeAllowlistDomains([domain])
                                }
                            }
                    }
                    .onDelete { offsets in
                        model.removeAllowlistDomains(offsets.map { model.settings.allowlist[$0] })
                    }
                }
            }
        }
        .readableWidth()
        .navigationTitle("Allowlist")
        .alert("That isn't a website address", isPresented: $isShowingInvalidDomain) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Enter a domain such as example.com.")
        }
    }

    private func add() {
        guard !newDomain.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        if model.addAllowlistDomain(newDomain) {
            newDomain = ""
        } else {
            isShowingInvalidDomain = true
        }
    }
}
