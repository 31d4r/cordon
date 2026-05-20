import SwiftUI

/// Main window with sidebar navigation and the protection toolbar.
struct ContentView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState

        NavigationSplitView {
            List(selection: $appState.selectedTab) {
                Section {
                    ForEach(AppTab.allCases) { tab in
                        Label(tab.title, systemImage: tab.icon)
                            .tag(tab)
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 170, ideal: 190, max: 220)
        } detail: {
            detailView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle(appState.selectedTab.title)
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        ProtectionStatusLabel()
                        ProtectionToggleButton()
                    }
                }
        }
        .frame(minWidth: 680, minHeight: 560)
        .alert("Error", isPresented: $appState.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(appState.errorMessage ?? "An unknown error occurred.")
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch appState.selectedTab {
        case .requests:
            RequestLogView()
        case .filterLists:
            FilterListsView()
        case .rules:
            RulesView()
        case .settings:
            SettingsView()
        }
    }
}

// MARK: - Protection Toolbar

/// Shows whether protection is on, off, or starting.
struct ProtectionStatusLabel: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: statusSymbol)
                .font(.subheadline)
                .foregroundStyle(statusColor)
                .symbolRenderingMode(.hierarchical)
                .frame(width: 16, height: 16)

            Text(statusText)
                .font(.subheadline)
                .lineLimit(1)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .fixedSize(horizontal: true, vertical: true)
    }

    private var statusSymbol: String {
        switch appState.proxyState {
        case .on: "checkmark.shield.fill"
        case .starting, .stopping: "shield.lefthalf.filled"
        case .off: "shield.slash"
        }
    }

    private var statusText: String {
        switch appState.proxyState {
        case .off: "Protection is off"
        case .starting: "Starting..."
        case .on: "Protection is active"
        case .stopping: "Stopping..."
        }
    }

    private var statusColor: Color {
        switch appState.proxyState {
        case .on: .green
        case .starting, .stopping: .orange
        case .off: .secondary
        }
    }
}

struct ProtectionToggleButton: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Button(actionTitle) {
            Task { await appState.toggleProxy() }
        }
        .buttonStyle(.borderedProminent)
        .disabled(appState.proxyState == .starting || appState.proxyState == .stopping)
    }

    private var actionTitle: String {
        switch appState.proxyState {
        case .off, .stopping: "Start Protection"
        case .on, .starting: "Stop Protection"
        }
    }
}

// MARK: - Shared Views

/// Small stat card used on the Requests tab.
struct MetricCard: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.title2)
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
