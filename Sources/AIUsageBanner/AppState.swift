import AIUsageKit
import AppKit
import Combine
import Foundation

@MainActor
final class AppState: ObservableObject {
    @Published var configuration: AppConfiguration {
        didSet {
            guard !isDemo else { return }
            do {
                try ConfigurationFile.save(configuration)
                configurationError = nil
            } catch {
                configurationError = error.localizedDescription
            }
            onConfigurationChanged?()
        }
    }
    @Published private(set) var usages: [AccountUsage]
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var configurationError: String?

    var onSnapshotChanged: (() -> Void)?
    var onConfigurationChanged: (() -> Void)?

    private let collector: UsageCollector
    private let isDemo: Bool
    private var refreshTask: Task<Void, Never>?

    init(demo: Bool = false, collector: UsageCollector = UsageCollector()) {
        isDemo = demo
        self.collector = collector
        if demo {
            configuration = .defaults()
            usages = Self.demoUsages
            lastUpdated = Date()
        } else {
            do {
                configuration = try ConfigurationFile.load()
                usages = []
            } catch {
                configuration = .defaults()
                usages = []
                configurationError = error.localizedDescription
            }
        }
    }

    deinit {
        refreshTask?.cancel()
    }

    func refresh() {
        guard !isDemo, !isRefreshing else { return }
        isRefreshing = true
        let profiles = configuration.accounts
        refreshTask = Task { [weak self] in
            guard let self else { return }
            let values = await collector.collect(profiles)
            guard !Task.isCancelled else { return }
            usages = values
            lastUpdated = Date()
            isRefreshing = false
            onSnapshotChanged?()
        }
    }

    func usage(id: String) -> AccountUsage? {
        usages.first { $0.id == id }
    }

    func selectedUsage(for service: ServiceKind) -> AccountUsage? {
        let id = service == .codex
            ? configuration.selectedCodexID
            : configuration.selectedClaudeID
        return usage(id: id)
    }

    func menuBarProfiles() -> [AccountProfile] {
        configuration.menuBarAccounts
    }

    func setMenuBarVisibility(id: String, visible: Bool) {
        guard configuration.accounts.contains(where: { $0.id == id && $0.isEnabled }) else {
            return
        }
        var updated = configuration
        var ids = updated.menuBarAccountIDs
        if visible {
            if !ids.contains(id) { ids.append(id) }
        } else {
            guard ids.count > 1 else { return }
            ids.removeAll { $0 == id }
        }
        updated.menuBarAccountIDs = ids
        updated.normalize()
        configuration = updated
    }

    func moveAccount(id: String, to targetID: String) {
        var updated = configuration
        updated.moveAccount(id: id, to: targetID)
        configuration = updated
    }

    func addAccount(service: ServiceKind) {
        let shortID = UUID().uuidString.lowercased()
        let base = ConfigurationFile.defaultDirectoryURL
            .appendingPathComponent("Profiles", isDirectory: true)
            .appendingPathComponent(service.displayName, isDirectory: true)
        let count = configuration.accounts.filter { $0.service == service }.count + 1
        let profile = AccountProfile(
            id: "\(service.rawValue)-\(shortID)",
            service: service,
            displayName: "\(service.displayName) \(count)",
            expectedPlan: service == .codex ? "plus" : "pro",
            configDirectory: base.appendingPathComponent(shortID, isDirectory: true).path)
        configuration.accounts.append(profile)
        configuration.normalize()
    }

    func renameAccount(id: String, to displayName: String) {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = configuration.accounts.firstIndex(where: { $0.id == id }),
              configuration.accounts[index].displayName != trimmed else { return }
        var updated = configuration
        updated.accounts[index].displayName = trimmed
        configuration = updated
    }

    func removeAccount(id: String) {
        var updated = configuration
        updated.accounts.removeAll { $0.id == id }
        updated.normalize()
        configuration = updated
    }

    func normalizeConfiguration() {
        var normalized = configuration
        normalized.normalize()
        if normalized != configuration {
            configuration = normalized
        }
    }

    func openConfigurationFile() {
        NSWorkspace.shared.activateFileViewerSelecting([ConfigurationFile.defaultURL])
    }

    static let demoUsages: [AccountUsage] = [
        demo("codex-pro", .codex, "Codex Pro", 24, 61, minutes: 48),
        demo("codex-plus", .codex, "Codex Plus", 8, 32, minutes: 102),
        demo("codex-go", .codex, "Codex Go", 44, 73, minutes: 217),
        demo("claude-one", .claude, "Claude 1", 35, 52, minutes: 86),
        AccountUsage(
            id: "claude-two",
            service: .claude,
            displayName: "Claude 2",
            plan: nil,
            windows: [],
            observedAt: nil,
            status: .loginRequired("Claude login required")),
    ]

    private static func demo(
        _ id: String,
        _ service: ServiceKind,
        _ name: String,
        _ fiveHourUsed: Double,
        _ weeklyUsed: Double,
        minutes: Int
    ) -> AccountUsage {
        AccountUsage(
            id: id,
            service: service,
            displayName: name,
            plan: service == .codex ? name.split(separator: " ").last.map(String.init)?.lowercased() : "pro",
            windows: [
                UsageWindow(
                    kind: .fiveHour,
                    usedPercent: fiveHourUsed,
                    resetsAt: Date().addingTimeInterval(Double(minutes * 60))),
                UsageWindow(
                    kind: .sevenDay,
                    usedPercent: weeklyUsed,
                    resetsAt: Date().addingTimeInterval(Double((minutes + 4_800) * 60))),
            ],
            observedAt: Date(),
            status: .ready)
    }
}
