import Foundation

public struct UsageCollector: Sendable {
    private let providers: [ServiceKind: any UsageProvider]
    private let cache: UsageCache

    public init(
        providers: [any UsageProvider] = [CodexUsageProvider(), ClaudeUsageProvider()],
        cache: UsageCache = UsageCache()
    ) {
        self.providers = Dictionary(uniqueKeysWithValues: providers.map { ($0.service, $0) })
        self.cache = cache
    }

    public func collect(_ profiles: [AccountProfile]) async -> [AccountUsage] {
        let enabled = profiles.filter(\.isEnabled)
        let fetched = await withTaskGroup(of: AccountUsage.self) { group in
            for profile in enabled {
                guard let provider = providers[profile.service] else { continue }
                group.addTask {
                    await provider.fetchUsage(for: profile)
                }
            }
            var values: [AccountUsage] = []
            for await value in group { values.append(value) }
            return values
        }
        let merged = await cache.merging(fetched)
        let order = Dictionary(uniqueKeysWithValues: enabled.enumerated().map { ($1.id, $0) })
        return merged.sorted { order[$0.id, default: .max] < order[$1.id, default: .max] }
    }
}
