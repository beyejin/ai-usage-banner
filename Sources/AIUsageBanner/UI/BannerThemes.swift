import AIUsageKit
import AppKit

struct StatusPresentation {
    let title: String
    let image: NSImage?
}

struct MenuBarAccount {
    let profile: AccountProfile
    let usage: AccountUsage?

    var remainingPercent: Double? {
        switch profile.service {
        case .codex:
            usage?.weeklyRemaining
        case .claude:
            usage?.sessionRemaining
        }
    }
}

enum MenuBarAccountLabeler {
    static func labels(for accounts: [MenuBarAccount]) -> [String] {
        let totals = Dictionary(grouping: accounts, by: { $0.profile.service }).mapValues(\.count)
        var seen: [ServiceKind: Int] = [:]

        return accounts.map { account in
            let service = account.profile.service
            seen[service, default: 0] += 1
            let label = service.shortLabel
            guard totals[service, default: 0] > 1 else { return label }
            return "\(label)\(seen[service, default: 0])"
        }
    }
}

protocol BannerTheme {
    var id: ThemeID { get }
    func presentation(
        accounts: [MenuBarAccount],
        configuration: AppConfiguration
    ) -> StatusPresentation
}

enum BannerThemeRegistry {
    static func theme(for id: ThemeID) -> any BannerTheme {
        switch id {
        case .dualBattery: DualBatteryTheme()
        case .minimalText: MinimalTextTheme()
        case .compactBatteries: CompactBatteriesTheme()
        }
    }
}

private struct DualBatteryTheme: BannerTheme {
    let id = ThemeID.dualBattery

    func presentation(
        accounts: [MenuBarAccount],
        configuration: AppConfiguration
    ) -> StatusPresentation {
        StatusPresentation(
            title: "",
            image: BatteryStatusRenderer.render(accounts: accounts))
    }
}

private struct MinimalTextTheme: BannerTheme {
    let id = ThemeID.minimalText

    func presentation(
        accounts: [MenuBarAccount],
        configuration: AppConfiguration
    ) -> StatusPresentation {
        let labels = MenuBarAccountLabeler.labels(for: accounts)
        let title = zip(labels, accounts).map { label, account in
            "\(label) \(format(account.remainingPercent))"
        }.joined(separator: " · ")
        return StatusPresentation(
            title: title,
            image: nil)
    }
}

private struct CompactBatteriesTheme: BannerTheme {
    let id = ThemeID.compactBatteries

    func presentation(
        accounts: [MenuBarAccount],
        configuration: AppConfiguration
    ) -> StatusPresentation {
        StatusPresentation(
            title: "",
            image: CompactBatteryStatusRenderer.render(
                accounts: accounts,
                scale: CGFloat(configuration.compactBatteryScale)))
    }
}

private func format(_ value: Double?) -> String {
    value.map { "\(Int($0.rounded()))%" } ?? "--"
}
