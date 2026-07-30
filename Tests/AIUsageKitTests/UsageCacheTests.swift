@testable import AIUsageKit
import Foundation
import Testing

@Suite("Usage cache")
struct UsageCacheTests {
    @Test func failedRefreshFallsBackToLastGoodUsage() async {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let url = directory.appendingPathComponent("cache.json")
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = UsageCache(fileURL: url)
        let good = AccountUsage(
            id: "codex-pro",
            service: .codex,
            displayName: "Codex Pro",
            plan: "pro",
            windows: [UsageWindow(kind: .sevenDay, usedPercent: 61, resetsAt: nil)],
            observedAt: Date(),
            status: .ready)
        _ = await cache.merging([good])

        let failed = AccountUsage.unavailable(
            profile: AccountProfile(
                id: "codex-pro",
                service: .codex,
                displayName: "Codex Pro",
                expectedPlan: "pro",
                configDirectory: "/tmp/none"),
            status: .unavailable("offline"))
        let values = await cache.merging([failed])

        #expect(values.first?.weeklyRemaining == 39)
        if case let .cached(message) = values.first?.status {
            #expect(message == "offline")
        } else {
            Issue.record("Expected cached status")
        }
    }
}
