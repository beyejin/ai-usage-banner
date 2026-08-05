@testable import AIUsageKit
import Foundation
import Testing

@Suite("Claude usage provider")
struct ClaudeUsageProviderTests {
    @Test func localHistoryFillsUsageWhenProfileHasNoToken() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let profileDirectory = root.appendingPathComponent("profile", isDirectory: true)
        let historyURL = root.appendingPathComponent("plan-usage-history.json")
        defer { try? FileManager.default.removeItem(at: root) }

        try FileManager.default.createDirectory(
            at: profileDirectory,
            withIntermediateDirectories: true)
        try Data(#"{"oauthAccount":{"organizationUuid":"org-one"}}"#.utf8)
            .write(to: profileDirectory.appendingPathComponent(".claude.json"))
        try Data(#"{"samples":[{"org":"org-one","t":3000,"u":{"fh":56,"sd":78}}]}"#.utf8)
            .write(to: historyURL)

        let profile = AccountProfile(
            id: "claude-one",
            service: .claude,
            displayName: "Claude 1",
            expectedPlan: "pro",
            configDirectory: profileDirectory.path)
        let usage = await ClaudeUsageProvider(planUsageHistoryURL: historyURL)
            .fetchUsage(for: profile)

        #expect(usage.window(.fiveHour)?.remainingPercent == 44)
        #expect(usage.window(.sevenDay)?.remainingPercent == 22)
        #expect(usage.observedAt == Date(timeIntervalSince1970: 3))
        #expect(usage.status == .cached("Using local Claude usage history"))
    }
}
