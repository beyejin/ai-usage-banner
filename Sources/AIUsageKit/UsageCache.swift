import Foundation

public actor UsageCache {
    private let fileURL: URL
    private var values: [String: AccountUsage]

    public init(
        fileURL: URL = ConfigurationFile.defaultDirectoryURL.appendingPathComponent("usage-cache.json")
    ) {
        self.fileURL = fileURL
        self.values = Self.read(from: fileURL)
    }

    public func merging(_ fresh: [AccountUsage]) -> [AccountUsage] {
        var output: [AccountUsage] = []
        for usage in fresh {
            if !usage.windows.isEmpty {
                values[usage.id] = usage.replacingStatus(.ready)
                output.append(usage)
            } else if let cached = values[usage.id] {
                let reason = usage.status.message ?? "Live refresh failed"
                output.append(AccountUsage(
                    id: usage.id,
                    service: usage.service,
                    displayName: usage.displayName,
                    plan: cached.plan,
                    windows: cached.windows,
                    observedAt: cached.observedAt,
                    status: .cached(reason)))
            } else {
                output.append(usage)
            }
        }
        save()
        return output
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(values).write(to: fileURL, options: .atomic)
        } catch {
            // Cache failure must never hide current usage.
        }
    }

    private static func read(from url: URL) -> [String: AccountUsage] {
        guard let data = try? Data(contentsOf: url) else { return [:] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([String: AccountUsage].self, from: data)) ?? [:]
    }
}
