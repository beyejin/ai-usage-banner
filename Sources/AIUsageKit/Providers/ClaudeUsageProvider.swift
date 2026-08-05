import Foundation
import Security

public struct ClaudeUsageProvider: UsageProvider {
    public let service = ServiceKind.claude
    private let planUsageHistoryURL: URL

    public init() {
        planUsageHistoryURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Claude/plan-usage-history.json")
    }

    init(planUsageHistoryURL: URL) {
        self.planUsageHistoryURL = planUsageHistoryURL
    }

    public func fetchUsage(for profile: AccountProfile) async -> AccountUsage {
        guard let token = readAccessToken(for: profile) else {
            return fallback(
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
                return fallback(profile: profile, status: .unavailable(ProviderMessage.requestFailed(.claude)))
            }
            if http.statusCode == 401 || http.statusCode == 403 {
                return fallback(
                    profile: profile,
                    status: .loginRequired(ProviderMessage.loginRequired(.claude)))
            }
            guard (200..<300).contains(http.statusCode) else {
                return fallback(
                    profile: profile,
                    status: .unavailable("Claude returned HTTP \(http.statusCode)"))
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
            return fallback(profile: profile, status: .unavailable(ProviderMessage.requestFailed(.claude)))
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

    private func fallback(
        profile: AccountProfile,
        status: ConnectionStatus
    ) -> AccountUsage {
        guard let organizationID = organizationID(for: profile),
              let data = try? Data(contentsOf: planUsageHistoryURL),
              let sample = ClaudePlanUsageHistoryParser.parse(
                  data,
                  organizationID: organizationID) else {
            return .unavailable(profile: profile, status: status)
        }

        let message: String
        if case .loginRequired = status {
            message = "Using local Claude usage history"
        } else {
            message = status.message ?? "Using local Claude usage history"
        }

        return AccountUsage(
            id: profile.id,
            service: profile.service,
            displayName: profile.displayName,
            plan: profile.expectedPlan.isEmpty ? nil : profile.expectedPlan,
            windows: sample.usage.windows,
            observedAt: sample.observedAt,
            status: .cached(message))
    }

    private func organizationID(for profile: AccountProfile) -> String? {
        let stateURL = profile.directoryURL.appendingPathComponent(".claude.json")
        guard let data = try? Data(contentsOf: stateURL),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = root["oauthAccount"] as? [String: Any],
              let organizationID = oauth["organizationUuid"] as? String,
              !organizationID.isEmpty else {
            return nil
        }
        return organizationID
    }
}
