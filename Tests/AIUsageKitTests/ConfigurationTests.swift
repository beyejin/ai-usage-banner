@testable import AIUsageKit
import Foundation
import Testing

@Suite("Configuration")
struct ConfigurationTests {
    @Test func defaultsContainRequestedFiveProfiles() {
        let home = URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true)
        let configuration = AppConfiguration.defaults(home: home)

        #expect(configuration.accounts.filter { $0.service == .codex }.count == 3)
        #expect(configuration.accounts.filter { $0.service == .claude }.count == 2)
        #expect(configuration.theme == .dualBattery)
        #expect(configuration.selectedCodexID == "codex-pro")
        #expect(configuration.selectedClaudeID == "claude-one")
    }

    @Test func normalizeSelectsAnEnabledAccount() {
        var configuration = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        configuration.accounts[0].isEnabled = false
        configuration.selectedCodexID = "missing"

        configuration.normalize()

        #expect(configuration.selectedCodexID == "codex-plus")
    }

    @Test func configurationRoundTrip() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let url = directory.appendingPathComponent("config.json")
        defer { try? FileManager.default.removeItem(at: directory) }
        let expected = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))

        try ConfigurationFile.save(expected, to: url)
        let actual = try ConfigurationFile.load(from: url)

        #expect(actual == expected)
    }
}
