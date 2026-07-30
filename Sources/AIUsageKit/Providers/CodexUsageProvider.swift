import Foundation

public struct CodexUsageProvider: UsageProvider {
    public let service = ServiceKind.codex

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> AccountUsage {
        let authURL = profile.directoryURL.appendingPathComponent("auth.json")
        guard let credentials = readCredentials(at: authURL) else {
            return fallback(
                profile: profile,
                status: .loginRequired(ProviderMessage.loginRequired(.codex)))
        }

        var request = URLRequest(url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!)
        request.timeoutInterval = 10
        request.setValue("Bearer \(credentials.token)", forHTTPHeaderField: "Authorization")
        if !credentials.accountID.isEmpty {
            request.setValue(credentials.accountID, forHTTPHeaderField: "ChatGPT-Account-Id")
        }
        request.setValue("ai-usage-banner/0.1", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return fallback(profile: profile, status: .unavailable(ProviderMessage.requestFailed(.codex)))
            }
            if http.statusCode == 401 || http.statusCode == 403 {
                return fallback(
                    profile: profile,
                    status: .loginRequired(ProviderMessage.loginRequired(.codex)))
            }
            guard (200..<300).contains(http.statusCode) else {
                return fallback(profile: profile, status: .unavailable("Codex returned HTTP \(http.statusCode)"))
            }
            let parsed = try CodexUsageResponseParser.parse(data)
            return AccountUsage(
                id: profile.id,
                service: profile.service,
                displayName: profile.displayName,
                plan: parsed.plan,
                windows: parsed.windows,
                observedAt: Date(),
                status: .ready)
        } catch {
            return fallback(profile: profile, status: .unavailable(ProviderMessage.requestFailed(.codex)))
        }
    }

    private func readCredentials(at url: URL) -> (token: String, accountID: String)? {
        guard let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tokens = root["tokens"] as? [String: Any],
              let token = tokens["access_token"] as? String,
              !token.isEmpty else {
            return nil
        }
        return (token, tokens["account_id"] as? String ?? "")
    }

    private func fallback(profile: AccountProfile, status: ConnectionStatus) -> AccountUsage {
        guard let parsed = latestSessionUsage(in: profile.directoryURL) else {
            return .unavailable(profile: profile, status: status)
        }
        return AccountUsage(
            id: profile.id,
            service: profile.service,
            displayName: profile.displayName,
            plan: parsed.plan,
            windows: parsed.windows,
            observedAt: latestSessionDate(in: profile.directoryURL),
            status: .cached(status.message ?? "Using local Codex session data"))
    }

    private func latestSessionUsage(in home: URL) -> ParsedUsage? {
        guard let url = latestSessionFile(in: home),
              let text = tail(of: url, byteCount: 2_000_000) else {
            return nil
        }
        return CodexSessionLogParser.parseLatest(in: text)
    }

    private func latestSessionDate(in home: URL) -> Date? {
        guard let url = latestSessionFile(in: home) else { return nil }
        return try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }

    private func latestSessionFile(in home: URL) -> URL? {
        let sessions = home.appendingPathComponent("sessions", isDirectory: true)
        guard let enumerator = FileManager.default.enumerator(
            at: sessions,
            includingPropertiesForKeys: [.contentModificationDateKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]) else {
            return nil
        }
        var newest: (URL, Date)?
        for case let url as URL in enumerator where url.pathExtension == "jsonl" {
            guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .isRegularFileKey]),
                  values.isRegularFile == true else { continue }
            let modified = values.contentModificationDate ?? .distantPast
            if newest == nil || modified > newest!.1 { newest = (url, modified) }
        }
        return newest?.0
    }

    private func tail(of url: URL, byteCount: UInt64) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        let size = (try? handle.seekToEnd()) ?? 0
        let offset = size > byteCount ? size - byteCount : 0
        try? handle.seek(toOffset: offset)
        guard let data = try? handle.readToEnd(),
              var text = String(data: data, encoding: .utf8) else { return nil }
        if offset > 0, let newline = text.firstIndex(of: "\n") {
            text = String(text[text.index(after: newline)...])
        }
        return text
    }
}
