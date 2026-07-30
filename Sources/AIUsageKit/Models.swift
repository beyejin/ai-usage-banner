import Foundation

public enum ServiceKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case codex
    case claude

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .codex: "Codex"
        case .claude: "Claude"
        }
    }

    public var shortLabel: String {
        switch self {
        case .codex: "X"
        case .claude: "C"
        }
    }
}

public enum UsageWindowKind: String, Codable, CaseIterable, Sendable {
    case fiveHour
    case sevenDay

    public var shortLabel: String {
        switch self {
        case .fiveHour: "5h"
        case .sevenDay: "7d"
        }
    }
}

public struct UsageWindow: Codable, Equatable, Sendable {
    public let kind: UsageWindowKind
    public let usedPercent: Double
    public let resetsAt: Date?

    public init(kind: UsageWindowKind, usedPercent: Double, resetsAt: Date?) {
        self.kind = kind
        self.usedPercent = min(100, max(0, usedPercent))
        self.resetsAt = resetsAt
    }

    public var remainingPercent: Double {
        min(100, max(0, 100 - usedPercent))
    }
}

public enum ConnectionStatus: Codable, Equatable, Sendable {
    case ready
    case cached(String)
    case loginRequired(String)
    case unavailable(String)

    public var message: String? {
        switch self {
        case .ready:
            nil
        case let .cached(message),
             let .loginRequired(message),
             let .unavailable(message):
            message
        }
    }

    public var hasProblem: Bool {
        if case .ready = self { return false }
        return true
    }
}

public struct AccountUsage: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let service: ServiceKind
    public let displayName: String
    public let plan: String?
    public let windows: [UsageWindow]
    public let observedAt: Date?
    public let status: ConnectionStatus

    public init(
        id: String,
        service: ServiceKind,
        displayName: String,
        plan: String?,
        windows: [UsageWindow],
        observedAt: Date?,
        status: ConnectionStatus
    ) {
        self.id = id
        self.service = service
        self.displayName = displayName
        self.plan = plan
        self.windows = windows
        self.observedAt = observedAt
        self.status = status
    }

    public func window(_ kind: UsageWindowKind) -> UsageWindow? {
        windows.first { $0.kind == kind }
    }

    public var weeklyRemaining: Double? {
        window(.sevenDay)?.remainingPercent
    }

    public var sessionRemaining: Double? {
        window(.fiveHour)?.remainingPercent
    }

    public func replacingStatus(_ status: ConnectionStatus) -> AccountUsage {
        AccountUsage(
            id: id,
            service: service,
            displayName: displayName,
            plan: plan,
            windows: windows,
            observedAt: observedAt,
            status: status)
    }
}

public struct AccountProfile: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var service: ServiceKind
    public var displayName: String
    public var expectedPlan: String
    public var configDirectory: String
    public var isEnabled: Bool

    public init(
        id: String,
        service: ServiceKind,
        displayName: String,
        expectedPlan: String,
        configDirectory: String,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.service = service
        self.displayName = displayName
        self.expectedPlan = expectedPlan
        self.configDirectory = configDirectory
        self.isEnabled = isEnabled
    }

    public var directoryURL: URL {
        URL(fileURLWithPath: NSString(string: configDirectory).expandingTildeInPath)
    }
}

public enum ThemeID: String, Codable, CaseIterable, Identifiable, Sendable {
    case dualBattery
    case minimalText
    case floatingStrip

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dualBattery: "Dual Battery"
        case .minimalText: "Minimal Text"
        case .floatingStrip: "Floating Strip"
        }
    }
}

public struct AppConfiguration: Codable, Equatable, Sendable {
    public var schemaVersion: Int
    public var accounts: [AccountProfile]
    public var selectedCodexID: String
    public var selectedClaudeID: String
    public var theme: ThemeID
    public var refreshIntervalSeconds: TimeInterval

    public init(
        schemaVersion: Int = 1,
        accounts: [AccountProfile],
        selectedCodexID: String,
        selectedClaudeID: String,
        theme: ThemeID = .dualBattery,
        refreshIntervalSeconds: TimeInterval = 120
    ) {
        self.schemaVersion = schemaVersion
        self.accounts = accounts
        self.selectedCodexID = selectedCodexID
        self.selectedClaudeID = selectedClaudeID
        self.theme = theme
        self.refreshIntervalSeconds = refreshIntervalSeconds
        normalize()
    }

    public mutating func normalize() {
        refreshIntervalSeconds = min(900, max(60, refreshIntervalSeconds))
        let enabled = accounts.filter(\.isEnabled)
        if !enabled.contains(where: { $0.id == selectedCodexID && $0.service == .codex }),
           let first = enabled.first(where: { $0.service == .codex }) {
            selectedCodexID = first.id
        }
        if !enabled.contains(where: { $0.id == selectedClaudeID && $0.service == .claude }),
           let first = enabled.first(where: { $0.service == .claude }) {
            selectedClaudeID = first.id
        }
    }

    public static func defaults(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> AppConfiguration {
        let support = home
            .appendingPathComponent("Library/Application Support/AIUsageBanner/Profiles", isDirectory: true)
        let accounts = [
            AccountProfile(
                id: "codex-pro",
                service: .codex,
                displayName: "Codex Pro",
                expectedPlan: "pro",
                configDirectory: home.appendingPathComponent(".codex", isDirectory: true).path),
            AccountProfile(
                id: "codex-plus",
                service: .codex,
                displayName: "Codex Plus",
                expectedPlan: "plus",
                configDirectory: support.appendingPathComponent("Codex/plus", isDirectory: true).path),
            AccountProfile(
                id: "codex-go",
                service: .codex,
                displayName: "Codex Go",
                expectedPlan: "go",
                configDirectory: support.appendingPathComponent("Codex/go", isDirectory: true).path),
            AccountProfile(
                id: "claude-one",
                service: .claude,
                displayName: "Claude 1",
                expectedPlan: "pro",
                configDirectory: support.appendingPathComponent("Claude/one", isDirectory: true).path),
            AccountProfile(
                id: "claude-two",
                service: .claude,
                displayName: "Claude 2",
                expectedPlan: "pro",
                configDirectory: support.appendingPathComponent("Claude/two", isDirectory: true).path),
        ]
        return AppConfiguration(
            accounts: accounts,
            selectedCodexID: "codex-pro",
            selectedClaudeID: "claude-one")
    }
}
