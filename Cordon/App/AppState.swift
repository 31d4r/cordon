import AppKit
import Foundation
import SwiftUI

/// Shared app state for the UI. Handles protection, config, and the request log.
@MainActor
@Observable
final class AppState {
    var proxyState: ProxyState = .off
    var selectedTab: AppTab = .requests
    var requestLog: [RequestLogEntry] = []
    var errorMessage: String?
    var showError = false
    var autostartEnabled = false
    var statusDetail = ""
    var blockedRequestCount = 0
    var allowedRequestCount = 0

    private let proxyService = ProxyService()
    private let configurationStore = AppConfigurationStore.shared
    private let autoStartManager = AutoStartManager()

    init() {
        autostartEnabled = autoStartManager.isEnabled()
        syncCertificateState()
        proxyService.onRequestEvent = { [weak self] entry in
            self?.appendLog(entry)
        }

        // Launch with protection on when started via LaunchAgent.
        if ProcessInfo.processInfo.arguments.contains("--start") {
            Task { await startProxy() }
        }
    }

    // MARK: - Configuration

    var configuration: AppConfiguration {
        configurationStore.configuration
    }

    var isCertificateReady: Bool {
        let store = CertificateStore(dataDirectory: configurationStore.dataDirectory)
        return store.hasLocalFiles && store.isTrustedInKeychain()
    }

    func refreshConfiguration() {
        configurationStore.reload()
        syncCertificateState()
    }

    func verifyCertificateTrust() {
        refreshConfiguration()
        if isCertificateReady {
            presentError("Cordon Personal CA is trusted. You can enable protection.")
        } else {
            presentError("The certificate is not trusted yet. Use Install / Reinstall Certificate.")
        }
    }

    private func syncCertificateState() {
        let store = CertificateStore(dataDirectory: configurationStore.dataDirectory)
        let installed = store.hasLocalFiles && store.isTrustedInKeychain()
        if configurationStore.configuration.certmanager.caInstalled != installed {
            try? configurationStore.setCAInstalled(installed)
            configurationStore.reload()
        }
    }

    // MARK: - Protection

    func startProxy() async {
        guard proxyState == .off else { return }
        proxyState = .starting
        errorMessage = nil
        statusDetail = "Loading filter lists..."

        guard isCertificateReady else {
            proxyState = .off
            presentError("Install and trust the Cordon certificate before enabling protection.")
            return
        }

        do {
            try await proxyService.start()
            proxyState = .on
            statusDetail = "\(proxyService.loadedRuleCount) rules · proxy \(proxyService.proxyPort) · pac \(proxyService.pacPort)"
            if proxyService.loadedRuleCount == 0 {
                presentError("Protection is on, but no filter rules were loaded. Check your network connection.")
            }
        } catch {
            proxyState = .off
            statusDetail = ""
            presentError(error.localizedDescription)
        }
    }

    func stopProxy() async {
        guard proxyState == .on || proxyState == .starting else { return }
        proxyState = .stopping

        do {
            try proxyService.stop()
            proxyState = .off
            statusDetail = ""
            blockedRequestCount = 0
            allowedRequestCount = 0
        } catch {
            proxyState = .off
            blockedRequestCount = 0
            allowedRequestCount = 0
            presentError(error.localizedDescription)
        }
    }

    func toggleProxy() async {
        switch proxyState {
        case .off:
            await startProxy()
        case .on:
            await stopProxy()
        case .starting, .stopping:
            break
        }
    }

    // MARK: - Certificate

    func installCertificate() {
        do {
            try proxyService.installCertificate()
            refreshConfiguration()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func reinstallCertificate() {
        do {
            try proxyService.reinstallCertificate()
            refreshConfiguration()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func uninstallCertificate() {
        do {
            try proxyService.uninstallCertificate()
            refreshConfiguration()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    // MARK: - Settings

    func setAutostart(_ enabled: Bool) {
        do {
            if enabled {
                try autoStartManager.enable()
            } else {
                try autoStartManager.disable()
            }
            autostartEnabled = enabled
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func toggleFilterList(_ list: FilterList, enabled: Bool) async {
        do {
            try configurationStore.toggleFilterList(url: list.url, enabled: enabled)
            refreshConfiguration()
            if proxyState == .on {
                await proxyService.reloadFilters()
            }
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func addFilterList(name: String, url: String) async {
        do {
            try configurationStore.addFilterList(
                FilterList(name: name, type: .custom, url: url, enabled: true)
            )
            refreshConfiguration()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func removeFilterList(_ list: FilterList) async {
        do {
            try configurationStore.removeFilterList(url: list.url)
            refreshConfiguration()
            if proxyState == .on {
                await proxyService.reloadFilters()
            }
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func saveRules(_ rules: String) async {
        let lines = rules
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        do {
            try configurationStore.setRules(lines)
            refreshConfiguration()
            if proxyState == .on {
                await proxyService.reloadFilters()
            }
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func saveIgnoredHosts(_ text: String) throws {
        let hosts = text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        try configurationStore.setIgnoredHosts(hosts)
        refreshConfiguration()
    }

    // MARK: - Request Log

    private func appendLog(_ entry: RequestLogEntry) {
        if entry.kind == .block {
            blockedRequestCount += 1
            requestLog.insert(entry, at: 0)
        } else if entry.kind == .allow {
            allowedRequestCount += 1
        }

        proxyService.refreshStats()
        statusDetail = "\(proxyService.loadedRuleCount) rules · \(allowedRequestCount + blockedRequestCount) proxied · \(blockedRequestCount) blocked"

        // Keep the log small in memory.
        if requestLog.count > 200 {
            requestLog.removeLast(requestLog.count - 200)
        }
    }

    private func presentError(_ message: String) {
        errorMessage = message
        showError = true

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Cordon"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

// MARK: - Tabs

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case requests
    case filterLists
    case rules
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .requests: "Requests"
        case .filterLists: "Filter Lists"
        case .rules: "Rules"
        case .settings: "Settings"
        }
    }

    var icon: String {
        switch self {
        case .requests: "shield.lefthalf.filled"
        case .filterLists: "line.3.horizontal.decrease.circle"
        case .rules: "chevron.left.forwardslash.chevron.right"
        case .settings: "gearshape"
        }
    }
}
