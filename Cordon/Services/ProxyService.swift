import Foundation

/// Starts and stops the blocking engine and reads block events from disk.
@MainActor
final class ProxyService {
    private let configurationStore = AppConfigurationStore.shared
    private let certificateStore: CertificateStore
    private let engineRunner: CordonEngineRunner

    var onRequestEvent: ((RequestLogEntry) -> Void)?
    private(set) var loadedRuleCount = 0
    private(set) var proxyPort = 0
    private(set) var pacPort = 0
    private(set) var assetPort = 0
    private(set) var proxiedConnectionCount = 0

    init() {
        certificateStore = CertificateStore(dataDirectory: configurationStore.dataDirectory)
        engineRunner = CordonEngineRunner(dataDirectory: configurationStore.dataDirectory)
    }

    // MARK: - Engine Lifecycle

    func start() async throws {
        let config = configurationStore.configuration

        guard config.certmanager.caInstalled || isCertificateReady else {
            throw ServiceError.missingCertificate
        }

        if !config.certmanager.caInstalled, isCertificateReady {
            try configurationStore.setCAInstalled(true)
        }

        loadedRuleCount = config.filter.filterLists.filter(\.enabled).count
        guard loadedRuleCount > 0 else {
            throw ServiceError.noFilterRules
        }

        let status = try await engineRunner.start { [weak self] entry in
            Task { @MainActor in
                self?.onRequestEvent?(entry)
            }
        }

        proxyPort = status.proxyPort
        pacPort = status.pacPort
        assetPort = status.assetPort

        if config.proxy.port != proxyPort {
            try configurationStore.setPort(proxyPort)
        }
    }

    func stop() throws {
        try engineRunner.stop()
        loadedRuleCount = 0
        proxyPort = 0
        pacPort = 0
        assetPort = 0
        proxiedConnectionCount = 0
    }

    func refreshStats() {
        proxiedConnectionCount = 0
    }

    func reloadFilters() async {
        guard proxyPort > 0 else { return }
        do {
            try stop()
            try await start()
        } catch {
            // Leave protection off if the engine fails to restart.
        }
    }

    // MARK: - Certificate

    var isCertificateReady: Bool {
        certificateStore.hasLocalFiles && certificateStore.isTrustedInKeychain()
    }

    func installCertificate() throws {
        try certificateStore.install()
        try configurationStore.setCAInstalled(true)
    }

    func reinstallCertificate() throws {
        try installCertificate()
    }

    func uninstallCertificate() throws {
        stopIfNeeded()
        try certificateStore.uninstall()
        try configurationStore.setCAInstalled(false)
    }

    private func stopIfNeeded() {
        do {
            try stop()
        } catch {
            // Engine may already be stopped.
        }
    }

    enum ServiceError: LocalizedError {
        case noFilterRules
        case missingCertificate

        var errorDescription: String? {
            switch self {
            case .noFilterRules:
                "No filter rules were loaded. Check your network connection and filter lists."
            case .missingCertificate:
                "Install the Cordon certificate before enabling protection."
            }
        }
    }
}
