import SwiftUI

/// Toggle filter lists by category.
struct FilterListsView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedType: FilterListType = .ads
    @State private var showAddSheet = false

    private var filteredLists: [FilterList] {
        appState.configuration.filter.filterLists.filter { $0.type == selectedType }
    }

    private var enabledCount: Int {
        filteredLists.filter(\.enabled).count
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("Category", selection: $selectedType) {
                    ForEach(FilterListType.allCases, id: \.self) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: 200)

                Spacer()

                Text("\(enabledCount) of \(filteredLists.count) enabled")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if selectedType == .custom {
                    Button("Add List", systemImage: "plus") {
                        showAddSheet = true
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)

            if filteredLists.isEmpty {
                ContentUnavailableView {
                    Label("No Lists", systemImage: "line.3.horizontal.decrease.circle")
                } description: {
                    Text("No filter lists in this category.")
                } actions: {
                    if selectedType == .custom {
                        Button("Add List") { showAddSheet = true }
                            .buttonStyle(.borderedProminent)
                    }
                }
            } else {
                List(filteredLists) { list in
                    FilterListRow(list: list)
                }
                .listStyle(.inset)
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddFilterListSheet()
        }
    }
}

// MARK: - Rows

private struct FilterListRow: View {
    @Environment(AppState.self) private var appState
    let list: FilterList

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(list.name)
                    .font(.body.weight(.medium))

                Text(list.url)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 8)

            Toggle("Enabled", isOn: Binding(
                get: { list.enabled },
                set: { newValue in
                    Task { await appState.toggleFilterList(list, enabled: newValue) }
                }
            ))
            .toggleStyle(.switch)
            .labelsHidden()

            if list.type == .custom {
                Button(role: .destructive) {
                    Task { await appState.removeFilterList(list) }
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .help("Remove list")
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Add Sheet

private struct AddFilterListSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var url = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    TextField("URL", text: $url)
                } footer: {
                    Text("Enter the URL of an EasyList-compatible filter list.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Filter List")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        Task {
                            await appState.addFilterList(name: name, url: url)
                            dismiss()
                        }
                    }
                    .disabled(name.isEmpty || url.isEmpty)
                }
            }
        }
        .frame(minWidth: 420, minHeight: 220)
    }
}

private extension FilterListType {
    var displayName: String {
        switch self {
        case .general: "General"
        case .ads: "Ads"
        case .privacy: "Privacy"
        case .malware: "Malware"
        case .regional: "Regional"
        case .digitalWellbeing: "Digital Wellbeing"
        case .custom: "Custom"
        }
    }
}
