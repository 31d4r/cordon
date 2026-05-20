import Foundation

/// Status written by cordon-engine when it is ready.
struct EngineStatus: Codable, Sendable {
    var running: Bool
    var proxyPort: Int
    var pacPort: Int
    var assetPort: Int
    var pid: Int
    var error: String?
}

/// Launches cordon-engine and tails block events from engine-events.jsonl.
@MainActor
final class CordonEngineRunner {
    private var process: Process?
    private var eventMonitorTask: Task<Void, Never>?
    private var eventsFileOffset: UInt64 = 0
    private let dataDirectory: URL

    init(dataDirectory: URL) {
        self.dataDirectory = dataDirectory
    }

    var statusFile: URL {
        dataDirectory.appendingPathComponent("engine-status.json")
    }

    var eventsFile: URL {
        dataDirectory.appendingPathComponent("engine-events.jsonl")
    }

    var engineExecutable: URL? {
        let bundled = Bundle.main.executableURL?
            .deletingLastPathComponent()
            .appendingPathComponent("cordon-engine")
        if let bundled, FileManager.default.isExecutableFile(atPath: bundled.path) {
            return bundled
        }

        return nil
    }

    // MARK: - Lifecycle

    func start(onEvent: @escaping @Sendable (RequestLogEntry) -> Void) async throws -> EngineStatus {
        try stopIfRunning()

        guard let executable = engineExecutable else {
            throw EngineError.missingBinary
        }

        try? FileManager.default.removeItem(at: statusFile)
        try? FileManager.default.removeItem(at: eventsFile)
        eventsFileOffset = 0

        let process = Process()
        process.executableURL = executable
        process.currentDirectoryURL = dataDirectory

        let logURL = dataDirectory.appendingPathComponent("engine.log")
        if !FileManager.default.fileExists(atPath: logURL.path) {
            FileManager.default.createFile(atPath: logURL.path, contents: nil)
        }
        process.standardOutput = try? FileHandle(forWritingTo: logURL)
        process.standardError = process.standardOutput

        try process.run()
        self.process = process

        startEventMonitor(onEvent: onEvent)

        let status = try await waitForReady(timeout: 120)
        guard status.running else {
            throw EngineError.startFailed(status.error ?? "The blocking engine failed to start.")
        }
        return status
    }

    func stop() throws {
        eventMonitorTask?.cancel()
        eventMonitorTask = nil

        if let process, process.isRunning {
            process.interrupt()
            let deadline = Date().addingTimeInterval(5)
            while process.isRunning, Date() < deadline {
                Thread.sleep(forTimeInterval: 0.1)
            }
            if process.isRunning {
                process.terminate()
            }
        }

        process = nil
    }

    // MARK: - Private

    private func stopIfRunning() throws {
        if process != nil {
            try stop()
        }

        if let status = try? readStatus(), status.running, status.pid > 0 {
            kill(pid_t(status.pid), SIGTERM)
        }
    }

    private func waitForReady(timeout: TimeInterval) async throws -> EngineStatus {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let process, !process.isRunning {
                let status = try readStatus()
                throw EngineError.startFailed(status?.error ?? "The blocking engine exited unexpectedly.")
            }

            if let status = try readStatus(), status.running {
                return status
            }

            try await Task.sleep(for: .milliseconds(200))
        }

        throw EngineError.startTimeout
    }

    private func readStatus() throws -> EngineStatus? {
        guard FileManager.default.fileExists(atPath: statusFile.path) else { return nil }
        let data = try Data(contentsOf: statusFile)
        return try JSONDecoder().decode(EngineStatus.self, from: data)
    }

    private func startEventMonitor(onEvent: @escaping @Sendable (RequestLogEntry) -> Void) {
        eventMonitorTask?.cancel()
        eventMonitorTask = Task { [eventsFile] in
            while !Task.isCancelled {
                await self.drainNewEvents(from: eventsFile, onEvent: onEvent)
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    private func drainNewEvents(
        from fileURL: URL,
        onEvent: @escaping @Sendable (RequestLogEntry) -> Void
    ) async {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let handle = try? FileHandle(forReadingFrom: fileURL)
        else {
            return
        }

        defer { try? handle.close() }

        try? handle.seek(toOffset: eventsFileOffset)
        guard let data = try? handle.readToEnd(), !data.isEmpty else { return }
        eventsFileOffset += UInt64(data.count)

        guard let content = String(data: data, encoding: .utf8) else { return }

        for line in content.split(whereSeparator: \.isNewline) {
            guard let lineData = String(line).data(using: .utf8),
                  let event = try? JSONDecoder().decode(EngineEvent.self, from: lineData),
                  event.kind == "block"
            else {
                continue
            }

            let rules = event.rules.map {
                MatchedRule(rawRule: $0.rawRule, filterName: $0.filterName)
            }

            let entry = RequestLogEntry(
                kind: .block,
                method: event.method,
                url: event.url,
                referer: event.referer,
                rules: rules,
                processName: event.processName
            )

            await MainActor.run {
                onEvent(entry)
            }
        }
    }

    enum EngineError: LocalizedError {
        case missingBinary
        case startTimeout
        case startFailed(String)

        var errorDescription: String? {
            switch self {
            case .missingBinary:
                "The Cordon blocking engine was not found. Rebuild the app from Xcode."
            case .startTimeout:
                "The blocking engine did not become ready in time."
            case .startFailed(let message):
                message
            }
        }
    }
}

// MARK: - Engine Events

private struct EngineEvent: Decodable {
    struct Rule: Decodable {
        let rawRule: String
        let filterName: String
    }

    let kind: String
    let method: String
    let url: String
    let referer: String?
    let processName: String
    let rules: [Rule]
}
