import Foundation
import Security

enum KeychainError: LocalizedError {
    case noCredentialsFound
    case invalidJSON
    case readFailed(status: OSStatus)
    case tokenExpired

    var errorDescription: String? {
        switch self {
        case .noCredentialsFound:
            return "No Claude Code credentials found. Please log in to Claude Code first."
        case .invalidJSON:
            return "Claude Code credentials are corrupted or invalid."
        case .readFailed(let status):
            return "Failed to read credentials from Keychain (status: \(status))."
        case .tokenExpired:
            return "OAuth token has expired. Please re-authenticate with Claude Code."
        }
    }
}

class KeychainService {
    static let shared = KeychainService()

    private let serviceName = "Claude Code-credentials"

    private init() {}

    /// Reads Claude Code OAuth credentials from system Keychain
    func readCredentials() throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = [
            "find-generic-password",
            "-s", serviceName,
            "-a", NSUserName(),
            "-w"
        ]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        let exitCode = process.terminationStatus

        if exitCode == 0 {
            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            guard let value = String(data: outputData, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) else {
                throw KeychainError.invalidJSON
            }
            return value
        } else if exitCode == 44 {
            throw KeychainError.noCredentialsFound
        } else {
            throw KeychainError.readFailed(status: OSStatus(exitCode))
        }
    }

    /// Extracts OAuth access token from credentials JSON
    func extractAccessToken() throws -> String {
        let jsonData = try readCredentials()

        guard let data = jsonData.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = json["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String else {
            throw KeychainError.invalidJSON
        }

        // Check if token is expired
        if let expiresAt = oauth["expiresAt"] as? TimeInterval {
            let expiryDate = Date(timeIntervalSince1970: expiresAt)
            if Date() > expiryDate {
                throw KeychainError.tokenExpired
            }
        }

        return token
    }

    /// Gets subscription info from credentials
    func getSubscriptionInfo() -> (type: String, scopes: [String])? {
        guard let jsonData = try? readCredentials(),
              let data = jsonData.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = json["claudeAiOauth"] as? [String: Any] else {
            return nil
        }

        let subType = oauth["subscriptionType"] as? String ?? "unknown"
        let scopes = oauth["scopes"] as? [String] ?? []

        return (subType, scopes)
    }
}
