import SwiftUI

/// Certificate, proxy, and app settings.
struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var ignoredHostsText = ""
    @State private var showUninstallConfirmation = false

    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: Binding(
                    get: { appState.autostartEnabled },
                    set: { appState.setAutostart($0) }
                ))

                LabeledContent("Version", value: AppConfiguration.appVersion)

                LabeledContent("Certificate") {
                    Label(
                        appState.isCertificateReady ? "Trusted" : "Not Installed",
                        systemImage: appState.isCertificateReady ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(appState.isCertificateReady ? .green : .orange)
                }
            } header: {
                Label("General", systemImage: "gearshape")
            }

            Section {
                LabeledContent("Proxy Port", value: appState.proxyState == .on ? "\(appState.configuration.proxy.port)" : "Off")

                if appState.proxyState == .on {
                    LabeledContent("Proxied", value: "\(appState.allowedRequestCount + appState.blockedRequestCount)")
                    LabeledContent("Blocked", value: "\(appState.blockedRequestCount)")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Ignored Hosts")
                        .font(.body)

                    TextEditor(text: $ignoredHostsText)
                        .font(.body.monospaced())
                        .frame(height: 100)
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                Button("Save Ignored Hosts") {
                    do {
                        try appState.saveIgnoredHosts(ignoredHostsText)
                    } catch {
                        appState.errorMessage = error.localizedDescription
                        appState.showError = true
                    }
                }
            } header: {
                Label("Proxy", systemImage: "network")
            }

            Section {
                Text("Cordon installs its root certificate into your login keychain. When macOS asks, click Always Trust.")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                Button("Install / Reinstall Certificate") {
                    appState.reinstallCertificate()
                }
                .disabled(appState.proxyState == .starting || appState.proxyState == .stopping)

                Button("Verify Certificate Trust") {
                    appState.verifyCertificateTrust()
                }

                Button("Uninstall Certificate", role: .destructive) {
                    showUninstallConfirmation = true
                }
                .disabled(!appState.isCertificateReady)
            } header: {
                Label("Certificate", systemImage: "checkmark.seal")
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    browserTip("Reinstall the certificate from this screen")
                    browserTip("In Brave or Chrome, disable Secure DNS in Privacy settings")
                    browserTip("In brave://flags or chrome://flags, disable Experimental QUIC protocol")
                    browserTip("Quit and reopen the browser after installing the certificate")
                }
                .font(.callout)
                .foregroundStyle(.secondary)
            } header: {
                Label("Browser Compatibility", systemImage: "globe")
            }
        }
        .formStyle(.grouped)
        .onAppear {
            ignoredHostsText = appState.configuration.proxy.ignoredHosts.joined(separator: "\n")
            appState.refreshConfiguration()
        }
        .confirmationDialog(
            "Uninstall the root certificate?",
            isPresented: $showUninstallConfirmation,
            titleVisibility: .visible
        ) {
            Button("Uninstall", role: .destructive) {
                appState.uninstallCertificate()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("HTTPS filtering requires the locally generated root certificate.")
        }
    }

    private func browserTip(_ text: String) -> some View {
        Label(text, systemImage: "circle.fill")
            .labelStyle(.browserTip)
    }
}

// MARK: - Label Style

private struct BrowserTipLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .top, spacing: 8) {
            configuration.icon
                .font(.system(size: 5))
                .foregroundStyle(.tertiary)
                .padding(.top, 6)
            configuration.title
        }
    }
}

private extension LabelStyle where Self == BrowserTipLabelStyle {
    static var browserTip: BrowserTipLabelStyle { BrowserTipLabelStyle() }
}
