import Foundation

public protocol UsageProvider: Sendable {
    var service: ServiceKind { get }
    func fetchUsage(for profile: AccountProfile) async -> AccountUsage
}

public struct ParsedUsage: Equatable, Sendable {
    public let plan: String?
    public let windows: [UsageWindow]

    public init(plan: String?, windows: [UsageWindow]) {
        self.plan = plan
        self.windows = windows
    }
}

enum ProviderMessage {
    static func loginRequired(_ service: ServiceKind) -> String {
        switch service {
        case .codex: "Codex login required"
        case .claude: "Claude login required"
        }
    }

    static func requestFailed(_ service: ServiceKind) -> String {
        "Could not refresh \(service.displayName) usage"
    }
}

extension AccountUsage {
    static func unavailable(
        profile: AccountProfile,
        status: ConnectionStatus
    ) -> AccountUsage {
        AccountUsage(
            id: profile.id,
            service: profile.service,
            displayName: profile.displayName,
            plan: nil,
            windows: [],
            observedAt: nil,
            status: status)
    }
}
