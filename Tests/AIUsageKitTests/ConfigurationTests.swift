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
        #expect(configuration.menuBarAccountIDs == ["codex-pro", "claude-one"])
        #expect(configuration.compactBatteryScale == 1.05)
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

    @Test func normalizeFiltersUnavailableAndDuplicateMenuBarAccounts() {
        var configuration = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        configuration.accounts[1].isEnabled = false
        configuration.menuBarAccountIDs = ["claude-two", "codex-plus", "claude-two", "codex-pro"]

        configuration.normalize()

        #expect(configuration.menuBarAccountIDs == ["codex-pro", "claude-two"])
    }

    @Test func olderConfigurationDefaultsToTheTwoLegacySelections() throws {
        let original = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        let encoded = try JSONEncoder().encode(original)
        var json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        json.removeValue(forKey: "menuBarAccountIDs")
        json.removeValue(forKey: "compactBatteryScale")
        let legacyData = try JSONSerialization.data(withJSONObject: json)

        let migrated = try JSONDecoder().decode(AppConfiguration.self, from: legacyData)

        #expect(migrated.menuBarAccountIDs == ["codex-pro", "claude-one"])
        #expect(migrated.compactBatteryScale == 1.05)
    }

    @Test func normalizeKeepsAtLeastOneMenuBarAccount() {
        var configuration = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        configuration.menuBarAccountIDs = []

        configuration.normalize()

        #expect(!configuration.menuBarAccountIDs.isEmpty)
    }

    @Test func menuBarAccountsFollowCardOrder() {
        var configuration = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        configuration.menuBarAccountIDs = ["claude-two", "codex-go", "codex-pro"]

        #expect(configuration.menuBarAccounts.map(\.id) == ["codex-pro", "codex-go", "claude-two"])
    }

    @Test func movingACardChangesTheVisibleMenuBarOrder() {
        var configuration = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        configuration.menuBarAccountIDs = ["codex-pro", "claude-one"]

        configuration.moveAccount(id: "claude-one", to: "codex-pro")

        #expect(configuration.accounts.map(\.id) == [
            "claude-one", "codex-pro", "codex-plus", "codex-go", "claude-two",
        ])
        #expect(configuration.menuBarAccounts.map(\.id) == ["claude-one", "codex-pro"])
        #expect(configuration.menuBarAccountIDs == ["claude-one", "codex-pro"])
    }

    @Test func schemaThreeMenuOrderMigratesIntoVisibleCardSlots() throws {
        let original = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        let encoded = try JSONEncoder().encode(original)
        var json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        json["schemaVersion"] = 3
        json["menuBarAccountIDs"] = ["claude-one", "codex-go", "codex-pro"]
        let legacyData = try JSONSerialization.data(withJSONObject: json)

        let migrated = try JSONDecoder().decode(AppConfiguration.self, from: legacyData)

        #expect(migrated.schemaVersion == 4)
        #expect(migrated.accounts.map(\.id) == [
            "claude-one", "codex-plus", "codex-go", "codex-pro", "claude-two",
        ])
        #expect(migrated.menuBarAccounts.map(\.id) == ["claude-one", "codex-go", "codex-pro"])
    }

    @Test func compactBatteryScaleIsClampedToSupportedBounds() {
        var configuration = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        configuration.compactBatteryScale = 0

        configuration.normalize()

        #expect(configuration.compactBatteryScale == 1.05)

        configuration.compactBatteryScale = 9

        configuration.normalize()

        #expect(configuration.compactBatteryScale == 2)
    }

    @Test func removedFloatingStripThemeMigratesToDualBattery() throws {
        let original = AppConfiguration.defaults(
            home: URL(fileURLWithPath: "/tmp/ai-usage-banner-test-home", isDirectory: true))
        let encoded = try JSONEncoder().encode(original)
        var json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        json["theme"] = "floatingStrip"
        let legacyData = try JSONSerialization.data(withJSONObject: json)

        let migrated = try JSONDecoder().decode(AppConfiguration.self, from: legacyData)

        #expect(migrated.theme == .dualBattery)
    }
}
