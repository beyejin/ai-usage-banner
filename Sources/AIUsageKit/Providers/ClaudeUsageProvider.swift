import Foundation
import Security

public struct ClaudeUsageProvider: UsageProvider {
    public let service = ServiceKind.claude

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> AccountUsage {
        guard let token = readAccessToken(for: profile) else {
            return .unavailable(
                profile: profile,
                status: .loginRequired(ProviderMessage.loginRequired(.claude)))
        }

        var request = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!)
        request.timeoutInterval = 10
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("ai-usage-banner/0.1", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return .unavailable(profile: profile, status: .unavailable(ProviderMessage.requestFailed(.claude)))
            }
            if http.statusCode == 401 || http.statusCode == 403 {
                return .unavailable(
                    profile: profile,
                    status: .loginRequired(ProviderMessage.loginRequired(.claude)))
            }
            guard (200..<300).contains(http.statusCode) else {
                return .unavailable(profile: profile, status: .unavailable("Claude returned HTTP \(http.statusCode)"))
            }
            let parsed = try ClaudeUsageResponseParser.parse(data)
            return AccountUsage(
                id: profile.id,
                service: profile.service,
                displayName: profile.displayName,
                plan: parsed.plan,
                windows: parsed.windows,
                observedAt: Date(),
                status: .ready)
        } catch {
            return .unavailable(profile: profile, status: .unavailable(ProviderMessage.requestFailed(.claude)))
        }
    }

    private func readAccessToken(for profile: AccountProfile) -> String? {
        let credentials = profile.directoryURL.appendingPathComponent(".credentials.json")
        if let data = try? Data(contentsOf: credentials),
           let token = accessToken(in: data) {
            return token
        }

        let standardClaude = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude", isDirectory: true)
            .standardizedFileURL
        guard profile.directoryURL.standardizedFileURL == standardClaude else { return nil }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "Claude Code-credentials",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return accessToken(in: data)
    }

    private func accessToken(in data: Data) -> String? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = root["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String,
              !token.isEmpty else {
            return nil
        }
        return token
    }
}
