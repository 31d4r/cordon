import Foundation

/// Registers Cordon to start at login using a LaunchAgent plist.
final nonisolated class AutoStartManager: Sendable {
    private let label = "com.eldartutnjic.Cordon"

    func isEnabled() -> Bool {
        guard let url = plistURL() else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }

    func enable() throws {
        guard !isEnabled() else { return }
        guard let executable = Bundle.main.executableURL else {
            throw AutoStartError.missingExecutable
        }

        let launchAgents = try launchAgentsDirectory()
        try FileManager.default.createDirectory(at: launchAgents, withIntermediateDirectories: true)

        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>\(label)</string>
            <key>Program</key>
            <string>\(executable.path)</string>
            <key>ProgramArguments</key>
            <array>
                <string>\(executable.path)</string>
                <string>--start</string>
            </array>
            <key>RunAtLoad</key>
            <true/>
            <key>ProcessType</key>
            <string>Interactive</string>
        </dict>
        </plist>
        """

        guard let url = plistURL() else { throw AutoStartError.missingPlistPath }
        try plist.write(to: url, atomically: true, encoding: .utf8)
    }

    func disable() throws {
        guard let url = plistURL(), FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }

    // MARK: - Private

    private func launchAgentsDirectory() throws -> URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return home.appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    }

    private func plistURL() -> URL? {
        try? launchAgentsDirectory().appendingPathComponent("\(label).plist")
    }

    enum AutoStartError: LocalizedError {
        case missingExecutable
        case missingPlistPath

        var errorDescription: String? {
            switch self {
            case .missingExecutable:
                "The application executable could not be located."
            case .missingPlistPath:
                "The LaunchAgents directory could not be located."
            }
        }
    }
}
