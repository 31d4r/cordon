import AppKit
import Foundation

/// Creates and installs the local root CA used for HTTPS filtering.
@MainActor
final class CertificateStore {
    private let folderURL: URL
    private let certPath: URL
    private let keyPath: URL
    private let commonName = "Cordon Personal CA"
    private let organization = "Cordon"
    private let systemKeychain = "/Library/Keychains/System.keychain"

    private var loginKeychain: String {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Keychains/login.keychain-db")
            .path
    }

    init(dataDirectory: URL) {
        folderURL = dataDirectory.appendingPathComponent("Certs", isDirectory: true)
        certPath = folderURL.appendingPathComponent("rootCA.pem")
        keyPath = folderURL.appendingPathComponent("rootCA-key.pem")
    }

    var hasLocalFiles: Bool {
        FileManager.default.fileExists(atPath: certPath.path)
            && FileManager.default.fileExists(atPath: keyPath.path)
    }

    func isTrustedInKeychain() -> Bool {
        certificateExists(in: loginKeychain)
    }

    // MARK: - Install

    func install() throws {
        if FileManager.default.fileExists(atPath: folderURL.path) {
            try? removeFromKeychains()
            try FileManager.default.removeItem(at: folderURL)
        }

        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        try generateCA()
        try installTrustedRoot()

        guard isTrustedInKeychain() else {
            throw CertificateError.trustVerificationFailed
        }
    }

    func reinstall() throws {
        try install()
    }

    func uninstall() throws {
        try? removeFromKeychains()

        if FileManager.default.fileExists(atPath: folderURL.path) {
            try FileManager.default.removeItem(at: folderURL)
        }
    }

    // MARK: - Keychain

    private func certificateExists(in keychain: String) -> Bool {
        do {
            _ = try PrivilegedCommand.runDirect(
                "/usr/bin/security",
                arguments: ["find-certificate", "-c", commonName, keychain]
            )
            return true
        } catch {
            return false
        }
    }

    private func generateCA() throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/openssl")
        process.arguments = [
            "req", "-x509", "-newkey", "rsa:3072",
            "-keyout", keyPath.path,
            "-out", certPath.path,
            "-days", "11680",
            "-nodes",
            "-subj", "/O=\(organization)/CN=\(commonName)"
        ]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            throw CertificateError.generationFailed(output)
        }

        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: keyPath.path)
    }

    private func installTrustedRoot() throws {
        NSApp.activate(ignoringOtherApps: true)

        // Remove old certs from failed installs.
        if certificateExists(in: systemKeychain) {
            _ = try? PrivilegedCommand.runShell(
                "/usr/bin/security delete-certificate -c \"\(commonName)\" \"\(systemKeychain)\"",
                prompt: "Cordon needs your password to remove an old system certificate."
            )
        }

        if certificateExists(in: loginKeychain) {
            _ = try? PrivilegedCommand.runDirect(
                "/usr/bin/security",
                arguments: ["delete-certificate", "-c", commonName, loginKeychain]
            )
        }

        // macOS shows the Always Trust dialog for this step.
        _ = try PrivilegedCommand.runDirect(
            "/usr/bin/security",
            arguments: [
                "add-trusted-cert", "-r", "trustRoot",
                "-p", "ssl",
                "-k", loginKeychain,
                certPath.path
            ]
        )
    }

    private func removeFromKeychains() throws {
        for keychain in [loginKeychain, systemKeychain] {
            try? removeFromKeychain(keychain)
        }
    }

    private func removeFromKeychain(_ keychain: String) throws {
        guard certificateExists(in: keychain) else { return }

        if keychain.contains("System.keychain") {
            _ = try PrivilegedCommand.runShell(
                "/usr/bin/security delete-certificate -c \"\(commonName)\" -t",
                prompt: "Cordon needs your password to remove its root certificate."
            )
        } else {
            _ = try PrivilegedCommand.runDirect(
                "/usr/bin/security",
                arguments: ["delete-certificate", "-c", commonName, keychain]
            )
        }
    }

    enum CertificateError: LocalizedError {
        case missingFiles
        case generationFailed(String)
        case trustVerificationFailed

        var errorDescription: String? {
            switch self {
            case .missingFiles:
                "The root certificate files could not be found."
            case .generationFailed(let details):
                "Failed to generate the root certificate. \(details)"
            case .trustVerificationFailed:
                "The certificate was not trusted. When macOS asks, click Always Trust, then try again."
            }
        }
    }
}
