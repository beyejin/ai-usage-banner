import AIUsageKit
import AppKit
import Foundation

enum LoginCommandLauncher {
    static func open(for profile: AccountProfile) throws {
        let executable = try executable(for: profile.service)
        try FileManager.default.createDirectory(
            at: profile.directoryURL,
            withIntermediateDirectories: true)

        let scripts = ConfigurationFile.defaultDirectoryURL
            .appendingPathComponent("Login Commands", isDirectory: true)
        try FileManager.default.createDirectory(at: scripts, withIntermediateDirectories: true)
        let safeID = profile.id.replacingOccurrences(
            of: "[^A-Za-z0-9_-]",
            with: "-",
            options: .regularExpression)
        let scriptURL = scripts.appendingPathComponent("login-\(safeID).command")
        let directory = shellQuote(profile.directoryURL.path)
        let binary = shellQuote(executable.path)
        let command: String
        switch profile.service {
        case .codex:
            command = "export CODEX_HOME=\(directory)\nexec \(binary) login --device-auth\n"
        case .claude:
            command = "export CLAUDE_CONFIG_DIR=\(directory)\nexec \(binary) auth login --claudeai\n"
        }
        let contents = "#!/bin/zsh\nset -e\n\(command)"
        try contents.write(to: scriptURL, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: scriptURL.path)
        NSWorkspace.shared.open(scriptURL)
    }

    private static func executable(for service: ServiceKind) throws -> URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let candidates: [URL]
        switch service {
        case .codex:
            candidates = [
                URL(fileURLWithPath: "/opt/homebrew/bin/codex"),
                URL(fileURLWithPath: "/usr/local/bin/codex"),
                home.appendingPathComponent(".local/bin/codex"),
            ]
        case .claude:
            candidates = [
                home.appendingPathComponent(".local/bin/claude"),
                URL(fileURLWithPath: "/opt/homebrew/bin/claude"),
                URL(fileURLWithPath: "/usr/local/bin/claude"),
            ]
        }
        if let url = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0.path) }) {
            return url
        }
        throw LoginLaunchError.executableMissing(service.displayName)
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

enum LoginLaunchError: LocalizedError {
    case executableMissing(String)

    var errorDescription: String? {
        switch self {
        case let .executableMissing(name):
            L10n.text("\(name) CLI를 찾지 못했습니다.", "Could not find the \(name) CLI.")
        }
    }
}
