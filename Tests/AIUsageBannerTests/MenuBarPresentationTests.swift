@testable import AIUsageBanner
@testable import AIUsageKit
import Testing

@Suite("Menu bar presentation")
struct MenuBarPresentationTests {
    @Test @MainActor func minimalTextShowsEveryVisibleAccountInCardOrder() {
        let state = AppState(demo: true)
        state.configuration.theme = .minimalText
        state.configuration.menuBarAccountIDs = ["codex-pro", "codex-plus", "claude-one"]
        let accounts = state.menuBarProfiles().map { profile in
            MenuBarAccount(profile: profile, usage: state.usage(id: profile.id))
        }

        let presentation = BannerThemeRegistry.theme(for: .minimalText).presentation(
            accounts: accounts,
            configuration: state.configuration)

        #expect(presentation.title == "X1 39% · X2 68% · C 65%")
    }

    @Test @MainActor func menuBarUsesWeeklyForCodexAndFiveHourForClaude() throws {
        let state = AppState(demo: true)
        let profiles = state.configuration.accounts
        let codexProfile = try #require(profiles.first { $0.id == "codex-pro" })
        let claudeProfile = try #require(profiles.first { $0.id == "claude-one" })

        let codex = MenuBarAccount(
            profile: codexProfile,
            usage: state.usage(id: codexProfile.id))
        let claude = MenuBarAccount(
            profile: claudeProfile,
            usage: state.usage(id: claudeProfile.id))

        #expect(codex.remainingPercent == 39)
        #expect(claude.remainingPercent == 65)
    }

    @Test @MainActor func dualBatteryGrowsWhenAnotherAccountIsVisible() throws {
        let state = AppState(demo: true)
        let profiles = state.configuration.accounts
        let twoAccounts = try ["codex-pro", "claude-one"].map { id in
            let profile = try #require(profiles.first { $0.id == id })
            return MenuBarAccount(profile: profile, usage: state.usage(id: id))
        }
        let threeAccounts = try ["codex-pro", "codex-plus", "claude-one"].map { id in
            let profile = try #require(profiles.first { $0.id == id })
            return MenuBarAccount(profile: profile, usage: state.usage(id: id))
        }
        let theme = BannerThemeRegistry.theme(for: .dualBattery)

        let twoAccountWidth = try #require(theme.presentation(
            accounts: twoAccounts,
            configuration: state.configuration).image).size.width
        let threeAccountWidth = try #require(theme.presentation(
            accounts: threeAccounts,
            configuration: state.configuration).image).size.width

        #expect(threeAccountWidth > twoAccountWidth)
    }

    @Test @MainActor func changingVisibilityKeepsTheCurrentTheme() {
        let state = AppState(demo: true)
        state.configuration.theme = .minimalText

        state.setMenuBarVisibility(id: "codex-plus", visible: true)

        #expect(state.configuration.theme == .minimalText)
        #expect(state.configuration.menuBarAccountIDs.contains("codex-plus"))
    }
}
