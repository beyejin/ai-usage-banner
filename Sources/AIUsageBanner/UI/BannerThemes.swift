import AIUsageKit
import AppKit

struct StatusPresentation {
    let title: String
    let image: NSImage?
    let showsFloatingStrip: Bool
}

protocol BannerTheme {
    var id: ThemeID { get }
    func presentation(codex: AccountUsage?, claude: AccountUsage?) -> StatusPresentation
}

enum BannerThemeRegistry {
    static func theme(for id: ThemeID) -> any BannerTheme {
        switch id {
        case .dualBattery: DualBatteryTheme()
        case .minimalText: MinimalTextTheme()
        case .floatingStrip: FloatingStripTheme()
        }
    }
}

private struct DualBatteryTheme: BannerTheme {
    let id = ThemeID.dualBattery

    func presentation(codex: AccountUsage?, claude: AccountUsage?) -> StatusPresentation {
        StatusPresentation(
            title: "",
            image: BatteryStatusRenderer.render(codex: codex, claude: claude),
            showsFloatingStrip: false)
    }
}

private struct MinimalTextTheme: BannerTheme {
    let id = ThemeID.minimalText

    func presentation(codex: AccountUsage?, claude: AccountUsage?) -> StatusPresentation {
        StatusPresentation(
            title: "X \(format(codex?.weeklyRemaining)) · C \(format(claude?.weeklyRemaining))",
            image: nil,
            showsFloatingStrip: false)
    }
}

private struct FloatingStripTheme: BannerTheme {
    let id = ThemeID.floatingStrip

    func presentation(codex: AccountUsage?, claude: AccountUsage?) -> StatusPresentation {
        StatusPresentation(
            title: "X \(format(codex?.weeklyRemaining)) · C \(format(claude?.weeklyRemaining))",
            image: nil,
            showsFloatingStrip: true)
    }
}

private func format(_ value: Double?) -> String {
    value.map { "\(Int($0.rounded()))%" } ?? "--"
}
