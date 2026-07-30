import Foundation

public enum ConfigurationFile {
    public static var defaultDirectoryURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/AIUsageBanner", isDirectory: true)
    }

    public static var defaultURL: URL {
        defaultDirectoryURL.appendingPathComponent("config.json")
    }

    public static func load(from url: URL = defaultURL) throws -> AppConfiguration {
        guard FileManager.default.fileExists(atPath: url.path) else {
            let configuration = AppConfiguration.defaults()
            try save(configuration, to: url)
            return configuration
        }
        let data = try Data(contentsOf: url)
        var configuration = try decoder.decode(AppConfiguration.self, from: data)
        configuration.normalize()
        return configuration
    }

    public static func save(_ configuration: AppConfiguration, to url: URL = defaultURL) throws {
        var normalized = configuration
        normalized.normalize()
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        let data = try encoder.encode(normalized)
        try data.write(to: url, options: .atomic)
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return encoder
    }()

    private static let decoder = JSONDecoder()
}
