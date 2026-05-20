import SwiftUI

/// Live list of blocked requests.
struct RequestLogView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            if appState.proxyState != .on {
                ContentUnavailableView {
                    Label("Protection Inactive", systemImage: "shield.slash")
                } description: {
                    Text("Start protection to inspect blocked network requests.")
                } actions: {
                    Button("Start Protection") {
                        Task { await appState.startProxy() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else if appState.requestLog.isEmpty {
                ContentUnavailableView {
                    Label("No Blocked Requests Yet", systemImage: "tray")
                } description: {
                    if appState.allowedRequestCount == 0 {
                        Text("No traffic has reached the proxy yet. Browse the web and blocked requests will appear here.")
                    } else {
                        Text("\(appState.allowedRequestCount) requests passed through. Blocked requests will appear here.")
                    }
                }
            } else {
                List(appState.requestLog) { entry in
                    RequestLogRow(entry: entry)
                }
                .listStyle(.inset)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if appState.proxyState == .on {
                RequestStatsHeader()
                    .padding(.horizontal)
                    .padding(.vertical, 12)
                    .background(.bar)
            }
        }
    }
}

// MARK: - Stats Header

private struct RequestStatsHeader: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        HStack(spacing: 12) {
            MetricCard(
                title: "Blocked",
                value: "\(appState.blockedRequestCount)",
                symbol: "hand.raised.fill"
            )
            MetricCard(
                title: "Proxied",
                value: "\(appState.allowedRequestCount + appState.blockedRequestCount)",
                symbol: "arrow.left.arrow.right"
            )
        }
    }
}

// MARK: - Log Row

private struct RequestLogRow: View {
    let entry: RequestLogEntry
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                detailRow("Method", entry.method)
                detailRow("URL", entry.url)
                if let referer = entry.referer {
                    detailRow("Referer", referer)
                }
                detailRow("Process", entry.processName)

                if !entry.rules.isEmpty {
                    GridRow {
                        Text("Rules")
                            .font(.subheadline.weight(.semibold))
                            .gridCellColumns(2)
                    }

                    ForEach(entry.rules, id: \.rawRule) { rule in
                        GridRow {
                            Text(rule.filterName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(rule.rawRule)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            .padding(.vertical, 6)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "xmark.shield.fill")
                    .foregroundStyle(.red)
                    .symbolRenderingMode(.hierarchical)

                VStack(alignment: .leading, spacing: 2) {
                    Text(hostname)
                        .font(.body.weight(.medium))
                        .lineLimit(1)

                    Text(entry.url)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Text(entry.createdAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
            Text(value)
                .textSelection(.enabled)
        }
    }

    private var hostname: String {
        URL(string: entry.url)?.host ?? entry.url
    }
}
